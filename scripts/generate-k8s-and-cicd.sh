#!/bin/bash

# Generate all Kubernetes manifests and Jenkins configuration

PROJECT_ROOT="$HOME/aws-eks-microservices-platform"
cd "$PROJECT_ROOT"

echo "🎯 Generating Kubernetes manifests and CI/CD configuration..."

# Create K8s directory structure
mkdir -p k8s/{microservices,postgres,redis,ingress}

# Namespace
cat > k8s/namespace.yaml << 'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: microservices
EOF

# ConfigMap for database
cat > k8s/postgres/configmap.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: postgres-config
  namespace: microservices
data:
  POSTGRES_DB: microservices_db
  POSTGRES_USER: admin
EOF

# PostgreSQL Secret
cat > k8s/postgres/secret.yaml << 'EOF'
apiVersion: v1
kind: Secret
metadata:
  name: postgres-secret
  namespace: microservices
type: Opaque
stringData:
  POSTGRES_PASSWORD: "SecurePassword123!"
EOF

# PostgreSQL Deployment
cat > k8s/postgres/deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: postgres
  namespace: microservices
spec:
  replicas: 1
  selector:
    matchLabels:
      app: postgres
  template:
    metadata:
      labels:
        app: postgres
    spec:
      containers:
      - name: postgres
        image: postgres:14-alpine
        ports:
        - containerPort: 5432
        envFrom:
        - configMapRef:
            name: postgres-config
        - secretRef:
            name: postgres-secret
        volumeMounts:
        - name: postgres-storage
          mountPath: /var/lib/postgresql/data
      volumes:
      - name: postgres-storage
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: postgres-service
  namespace: microservices
spec:
  selector:
    app: postgres
  ports:
  - port: 5432
    targetPort: 5432
EOF

# Redis Deployment
cat > k8s/redis/deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
  namespace: microservices
spec:
  replicas: 1
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
      - name: redis
        image: redis:7-alpine
        ports:
        - containerPort: 6379
---
apiVersion: v1
kind: Service
metadata:
  name: redis-service
  namespace: microservices
spec:
  selector:
    app: redis
  ports:
  - port: 6379
    targetPort: 6379
EOF

# User Service
cat > k8s/microservices/user-service.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: user-service
  namespace: microservices
spec:
  replicas: 2
  selector:
    matchLabels:
      app: user-service
  template:
    metadata:
      labels:
        app: user-service
    spec:
      containers:
      - name: user-service
        image: ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/user-service:latest
        ports:
        - containerPort: 3001
        env:
        - name: DB_HOST
          value: "postgres-service"
        - name: DB_PORT
          value: "5432"
        - name: DB_NAME
          value: "microservices_db"
        - name: DB_USER
          value: "admin"
        - name: DB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: postgres-secret
              key: POSTGRES_PASSWORD
        - name: REDIS_HOST
          value: "redis-service"
        - name: JWT_SECRET
          value: "your-secret-key-change-in-production"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: user-service
  namespace: microservices
spec:
  selector:
    app: user-service
  ports:
  - port: 3001
    targetPort: 3001
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: user-service-hpa
  namespace: microservices
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: user-service
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
EOF

# Product Service
cat > k8s/microservices/product-service.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: product-service
  namespace: microservices
spec:
  replicas: 2
  selector:
    matchLabels:
      app: product-service
  template:
    metadata:
      labels:
        app: product-service
    spec:
      containers:
      - name: product-service
        image: ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/product-service:latest
        ports:
        - containerPort: 3002
        env:
        - name: DB_HOST
          value: "postgres-service"
        - name: DB_PORT
          value: "5432"
        - name: DB_NAME
          value: "microservices_db"
        - name: DB_USER
          value: "admin"
        - name: DB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: postgres-secret
              key: POSTGRES_PASSWORD
        - name: REDIS_HOST
          value: "redis-service"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: product-service
  namespace: microservices
spec:
  selector:
    app: product-service
  ports:
  - port: 3002
    targetPort: 3002
EOF

# Order Service
cat > k8s/microservices/order-service.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: order-service
  namespace: microservices
spec:
  replicas: 2
  selector:
    matchLabels:
      app: order-service
  template:
    metadata:
      labels:
        app: order-service
    spec:
      containers:
      - name: order-service
        image: ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/order-service:latest
        ports:
        - containerPort: 3003
        env:
        - name: DB_HOST
          value: "postgres-service"
        - name: DB_PORT
          value: "5432"
        - name: DB_NAME
          value: "microservices_db"
        - name: DB_USER
          value: "admin"
        - name: DB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: postgres-secret
              key: POSTGRES_PASSWORD
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: order-service
  namespace: microservices
spec:
  selector:
    app: order-service
  ports:
  - port: 3003
    targetPort: 3003
EOF

# Notification Service
cat > k8s/microservices/notification-service.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notification-service
  namespace: microservices
spec:
  replicas: 2
  selector:
    matchLabels:
      app: notification-service
  template:
    metadata:
      labels:
        app: notification-service
    spec:
      containers:
      - name: notification-service
        image: ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/notification-service:latest
        ports:
        - containerPort: 3004
        env:
        - name: REDIS_HOST
          value: "redis-service"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: notification-service
  namespace: microservices
spec:
  selector:
    app: notification-service
  ports:
  - port: 3004
    targetPort: 3004
EOF

# API Gateway
cat > k8s/microservices/api-gateway.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway
  namespace: microservices
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api-gateway
  template:
    metadata:
      labels:
        app: api-gateway
    spec:
      containers:
      - name: api-gateway
        image: ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/api-gateway:latest
        ports:
        - containerPort: 3000
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: api-gateway
  namespace: microservices
spec:
  type: LoadBalancer
  selector:
    app: api-gateway
  ports:
  - port: 80
    targetPort: 3000
EOF

# Ingress
cat > k8s/ingress/ingress.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: microservices-ingress
  namespace: microservices
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
spec:
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: api-gateway
            port:
              number: 80
EOF

# Jenkinsfile
cat > Jenkinsfile << 'EOF'
pipeline {
    agent any
    
    environment {
        AWS_REGION = 'us-east-1'
        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
        EKS_CLUSTER = 'eks-microservices-cluster'
    }
    
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Build Images') {
            parallel {
                stage('User Service') {
                    steps {
                        dir('microservices/user-service') {
                            sh 'docker build -t user-service:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Product Service') {
                    steps {
                        dir('microservices/product-service') {
                            sh 'docker build -t product-service:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Order Service') {
                    steps {
                        dir('microservices/order-service') {
                            sh 'docker build -t order-service:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Notification Service') {
                    steps {
                        dir('microservices/notification-service') {
                            sh 'docker build -t notification-service:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('API Gateway') {
                    steps {
                        dir('microservices/api-gateway') {
                            sh 'docker build -t api-gateway:${BUILD_NUMBER} .'
                        }
                    }
                }
            }
        }
        
        stage('Push to ECR') {
            steps {
                script {
                    sh '''
                        aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}
                        
                        for service in user-service product-service order-service notification-service api-gateway; do
                            docker tag ${service}:${BUILD_NUMBER} ${ECR_REGISTRY}/${service}:${BUILD_NUMBER}
                            docker tag ${service}:${BUILD_NUMBER} ${ECR_REGISTRY}/${service}:latest
                            docker push ${ECR_REGISTRY}/${service}:${BUILD_NUMBER}
                            docker push ${ECR_REGISTRY}/${service}:latest
                        done
                    '''
                }
            }
        }
        
        stage('Deploy to EKS') {
            steps {
                script {
                    sh '''
                        aws eks update-kubeconfig --region ${AWS_REGION} --name ${EKS_CLUSTER}
                        kubectl apply -f k8s/namespace.yaml
                        kubectl apply -f k8s/postgres/
                        kubectl apply -f k8s/redis/
                        kubectl apply -f k8s/microservices/
                        kubectl rollout status deployment -n microservices
                    '''
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                sh 'kubectl get pods -n microservices'
                sh 'kubectl get svc -n microservices'
            }
        }
    }
    
    post {
        success {
            echo 'Deployment successful!'
        }
        failure {
            echo 'Deployment failed!'
        }
    }
}
EOF

# Build and push script
cat > scripts/build-and-push.sh << 'EOF'
#!/bin/bash
set -e

AWS_REGION="us-east-1"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "🔐 Logging into ECR..."
aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}

SERVICES=("user-service" "product-service" "order-service" "notification-service" "api-gateway")

for service in "${SERVICES[@]}"; do
    echo "🏗️  Building ${service}..."
    cd microservices/${service}
    docker build -t ${service}:latest .
    
    echo "📤 Pushing ${service} to ECR..."
    docker tag ${service}:latest ${ECR_REGISTRY}/${service}:latest
    docker push ${ECR_REGISTRY}/${service}:latest
    
    cd ../..
done

echo "✅ All services built and pushed successfully!"
EOF

chmod +x scripts/build-and-push.sh

# Deploy script
cat > scripts/deploy.sh << 'EOF'
#!/bin/bash
set -e

echo "🚀 Deploying to EKS..."

# Update kubeconfig
aws eks update-kubeconfig --region us-east-1 --name eks-microservices-cluster

# Replace ACCOUNT_ID in manifests
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
find k8s -name "*.yaml" -exec sed -i.bak "s/ACCOUNT_ID/${AWS_ACCOUNT_ID}/g" {} \;

# Deploy
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/postgres/
kubectl apply -f k8s/redis/
sleep 10
kubectl apply -f k8s/microservices/

echo "⏳ Waiting for deployments..."
kubectl wait --for=condition=available --timeout=300s deployment --all -n microservices

echo "✅ Deployment complete!"
kubectl get pods -n microservices
kubectl get svc -n microservices
EOF

chmod +x scripts/deploy.sh

# .gitignore
cat > .gitignore << 'EOF'
# Terraform
.terraform/
*.tfstate
*.tfstate.backup
.terraform.lock.hcl
terraform.tfvars

# Node
node_modules/
npm-debug.log
package-lock.json

# IDE
.vscode/
.idea/
*.swp

# OS
.DS_Store
Thumbs.db

# Secrets
*.pem
*.key
secrets/

# Backups
*.bak
EOF

# LICENSE
cat > LICENSE << 'EOF'
MIT License

Copyright (c) 2026

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

echo "✅ All Kubernetes manifests and CI/CD configuration created!"
echo "📦 Project is ready to deploy!"
