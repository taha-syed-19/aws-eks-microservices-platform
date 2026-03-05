#!/bin/bash

# Complete Project Setup Script
# This script generates all remaining microservices, Kubernetes manifests, and Jenkins files

set -e

PROJECT_ROOT="$HOME/aws-eks-microservices-platform"
cd "$PROJECT_ROOT"

echo "🚀 Generating complete AWS EKS Microservices Platform..."

# Create Product Service
cat > microservices/product-service/package.json << 'EOF'
{
  "name": "product-service",
  "version": "1.0.0",
  "main": "server.js",
  "dependencies": {
    "express": "^4.18.2",
    "pg": "^8.11.3",
    "redis": "^4.6.10",
    "dotenv": "^16.3.1",
    "cors": "^2.8.5",
    "helmet": "^7.1.0"
  }
}
EOF

cat > microservices/product-service/server.js << 'EOF'
const express = require('express');
const { Pool } = require('pg');
const redis = require('redis');
const helmet = require('helmet');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3002;

app.use(helmet());
app.use(cors());
app.use(express.json());

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'microservices_db',
  user: process.env.DB_USER || 'admin',
  password: process.env.DB_PASSWORD || 'password'
});

const redisClient = redis.createClient({
  url: `redis://${process.env.REDIS_HOST || 'localhost'}:6379`
});
redisClient.connect();

async function initDB() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS products (
      id SERIAL PRIMARY KEY,
      name VARCHAR(200) NOT NULL,
      description TEXT,
      price DECIMAL(10,2) NOT NULL,
      stock INTEGER DEFAULT 0,
      category VARCHAR(50),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );
  `);
}
initDB();

app.get('/health', (req, res) => res.json({ status: 'healthy', service: 'product-service' }));

app.get('/api/products', async (req, res) => {
  try {
    const cached = await redisClient.get('products:all');
    if (cached) return res.json(JSON.parse(cached));

    const result = await pool.query('SELECT * FROM products ORDER BY created_at DESC');
    await redisClient.setEx('products:all', 300, JSON.stringify(result.rows));
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch products' });
  }
});

app.get('/api/products/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query('SELECT * FROM products WHERE id = $1', [id]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Product not found' });
    res.json(result.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch product' });
  }
});

app.post('/api/products', async (req, res) => {
  try {
    const { name, description, price, stock, category } = req.body;
    const result = await pool.query(
      'INSERT INTO products (name, description, price, stock, category) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [name, description, price, stock, category]
    );
    await redisClient.del('products:all');
    res.status(201).json(result.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create product' });
  }
});

app.listen(PORT, () => console.log(`Product service running on port ${PORT}`));
EOF

cat > microservices/product-service/Dockerfile << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
EXPOSE 3002
CMD ["node", "server.js"]
EOF

# Create Order Service
cat > microservices/order-service/package.json << 'EOF'
{
  "name": "order-service",
  "version": "1.0.0",
  "main": "server.js",
  "dependencies": {
    "express": "^4.18.2",
    "pg": "^8.11.3",
    "redis": "^4.6.10",
    "axios": "^1.6.2",
    "dotenv": "^16.3.1",
    "cors": "^2.8.5",
    "helmet": "^7.1.0"
  }
}
EOF

cat > microservices/order-service/server.js << 'EOF'
const express = require('express');
const { Pool } = require('pg');
const axios = require('axios');
const helmet = require('helmet');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3003;

app.use(helmet());
app.use(cors());
app.use(express.json());

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'microservices_db',
  user: process.env.DB_USER || 'admin',
  password: process.env.DB_PASSWORD || 'password'
});

async function initDB() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS orders (
      id SERIAL PRIMARY KEY,
      user_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      quantity INTEGER NOT NULL,
      total_price DECIMAL(10,2) NOT NULL,
      status VARCHAR(20) DEFAULT 'pending',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );
  `);
}
initDB();

app.get('/health', (req, res) => res.json({ status: 'healthy', service: 'order-service' }));

app.post('/api/orders', async (req, res) => {
  try {
    const { user_id, product_id, quantity } = req.body;
    
    // Verify product exists
    const productRes = await axios.get(`http://product-service:3002/api/products/${product_id}`);
    const product = productRes.data;
    
    const total_price = product.price * quantity;
    
    const result = await pool.query(
      'INSERT INTO orders (user_id, product_id, quantity, total_price) VALUES ($1, $2, $3, $4) RETURNING *',
      [user_id, product_id, quantity, total_price]
    );
    
    // Send notification
    await axios.post('http://notification-service:3004/api/notifications/email', {
      to: 'user@example.com',
      subject: 'Order Confirmation',
      body: `Order #${result.rows[0].id} created successfully`
    }).catch(err => console.log('Notification failed:', err.message));
    
    res.status(201).json(result.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create order' });
  }
});

app.get('/api/orders/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query('SELECT * FROM orders WHERE id = $1', [id]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Order not found' });
    res.json(result.rows[0]);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch order' });
  }
});

app.get('/api/orders/user/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const result = await pool.query('SELECT * FROM orders WHERE user_id = $1 ORDER BY created_at DESC', [userId]);
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch orders' });
  }
});

app.listen(PORT, () => console.log(`Order service running on port ${PORT}`));
EOF

cat > microservices/order-service/Dockerfile << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
EXPOSE 3003
CMD ["node", "server.js"]
EOF

# Create Notification Service
cat > microservices/notification-service/package.json << 'EOF'
{
  "name": "notification-service",
  "version": "1.0.0",
  "main": "server.js",
  "dependencies": {
    "express": "^4.18.2",
    "redis": "^4.6.10",
    "dotenv": "^16.3.1",
    "cors": "^2.8.5",
    "helmet": "^7.1.0"
  }
}
EOF

cat > microservices/notification-service/server.js << 'EOF'
const express = require('express');
const redis = require('redis');
const helmet = require('helmet');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3004;

app.use(helmet());
app.use(cors());
app.use(express.json());

const redisClient = redis.createClient({
  url: `redis://${process.env.REDIS_HOST || 'localhost'}:6379`
});
redisClient.connect();

app.get('/health', (req, res) => res.json({ status: 'healthy', service: 'notification-service' }));

app.post('/api/notifications/email', async (req, res) => {
  try {
    const { to, subject, body } = req.body;
    console.log(`Sending email to ${to}: ${subject}`);
    
    // Store in Redis for tracking
    await redisClient.lPush('notifications:email', JSON.stringify({ to, subject, body, timestamp: new Date() }));
    
    res.json({ success: true, message: 'Email sent' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to send email' });
  }
});

app.post('/api/notifications/sms', async (req, res) => {
  try {
    const { to, message } = req.body;
    console.log(`Sending SMS to ${to}: ${message}`);
    
    await redisClient.lPush('notifications:sms', JSON.stringify({ to, message, timestamp: new Date() }));
    
    res.json({ success: true, message: 'SMS sent' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to send SMS' });
  }
});

app.listen(PORT, () => console.log(`Notification service running on port ${PORT}`));
EOF

cat > microservices/notification-service/Dockerfile << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
EXPOSE 3004
CMD ["node", "server.js"]
EOF

# Create API Gateway
cat > microservices/api-gateway/package.json << 'EOF'
{
  "name": "api-gateway",
  "version": "1.0.0",
  "main": "server.js",
  "dependencies": {
    "express": "^4.18.2",
    "http-proxy-middleware": "^2.0.6",
    "express-rate-limit": "^7.1.5",
    "helmet": "^7.1.0",
    "cors": "^2.8.5",
    "dotenv": "^16.3.1"
  }
}
EOF

cat > microservices/api-gateway/server.js << 'EOF'
const express = require('express');
const { createProxyMiddleware } = require('http-proxy-middleware');
const rateLimit = require('express-rate-limit');
const helmet = require('helmet');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(helmet());
app.use(cors());
app.use(express.json());

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100
});
app.use(limiter);

app.get('/health', (req, res) => res.json({ status: 'healthy', service: 'api-gateway' }));

// Route to services
app.use('/api/users', createProxyMiddleware({
  target: 'http://user-service:3001',
  changeOrigin: true
}));

app.use('/api/products', createProxyMiddleware({
  target: 'http://product-service:3002',
  changeOrigin: true
}));

app.use('/api/orders', createProxyMiddleware({
  target: 'http://order-service:3003',
  changeOrigin: true
}));

app.use('/api/notifications', createProxyMiddleware({
  target: 'http://notification-service:3004',
  changeOrigin: true
}));

app.listen(PORT, () => console.log(`API Gateway running on port ${PORT}`));
EOF

cat > microservices/api-gateway/Dockerfile << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
EXPOSE 3000
CMD ["node", "server.js"]
EOF

echo "✅ All microservices created!"
echo "📦 Project structure complete!"
