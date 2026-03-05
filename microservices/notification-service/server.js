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
