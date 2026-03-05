# 🚀 AWS EKS Microservices Platform

A complete production-ready microservices platform deployed on AWS EKS with CI/CD pipeline, monitoring, and auto-scaling.

[![AWS](https://img.shields.io/badge/AWS-EKS-orange.svg)](https://aws.amazon.com/eks/)
[![Terraform](https://img.shields.io/badge/IaC-Terraform-purple.svg)](https://www.terraform.io/)
[![Jenkins](https://img.shields.io/badge/CI/CD-Jenkins-red.svg)](https://www.jenkins.io/)
[![Node.js](https://img.shields.io/badge/Node.js-18.x-green.svg)](https://nodejs.org/)

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Microservices](#microservices)
- [Infrastructure](#infrastructure)
- [CI/CD Pipeline](#cicd-pipeline)
- [Monitoring](#monitoring)

## 🎯 Overview

This platform demonstrates a production-grade e-commerce microservices architecture with:

- **5 Microservices**: User, Product, Order, Notification, API Gateway
- **AWS EKS**: Managed Kubernetes cluster
- **Terraform**: Infrastructure as Code
- **Jenkins**: CI/CD automation
- **Redis**: Caching layer
- **PostgreSQL**: Primary database
- **ECR**: Container registry
- **Auto-scaling**: HPA and Cluster Autoscaler

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     AWS Cloud                            │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │              EKS Cluster                        │    │
│  │                                                 │    │
│  │  ┌──────────────┐      ┌──────────────┐       │    │
│  │  │ API Gateway  │◄─────┤   Ingress    │       │    │
│  │  └──────┬───────┘      └──────────────┘       │    │
│  │         │                                       │    │
│  │    ┌────┴────┬────────┬────────┐              │    │
│  │    │         │        │        │               │    │
│  │  ┌─▼──┐   ┌─▼──┐  ┌─▼──┐  ┌─▼──┐            │    │
│  │  │User│   │Prod│  │Ordr│  │Notf│            │    │
│  │  │Svc │   │Svc │  │Svc │  │Svc │            │    │
│  │  └─┬──┘   └─┬──┘  └─┬──┘  └────┘            │    │
│  │    │        │       │                         │    │
│  │  ┌─▼────────▼───────▼──┐   ┌──────────┐     │    │
│  │  │    PostgreSQL       │   │  Redis   │     │    │
│  │  └─────────────────────┘   └──────────┘     │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐         │
│  │   ECR    │    │ Jenkins  │    │   RDS    │         │
│  └──────────┘    └──────────┘    └──────────┘         │
└─────────────────────────────────────────────────────────┘
```

## 📦 Prerequisites

### Required Tools

1. **AWS Account** with admin access
2. **AWS CLI** (v2.x)
3. **Terraform** (v1.0+)
4. **kubectl** (v1.28+)
5. **Docker** (v20.x+)
6. **Node.js** (v18.x+)

### Installation Guides

See [docs/INSTALLATION.md](docs/INSTALLATION.md) for detailed installation instructions.

## 🚀 Quick Start

### Step 1: Clone Repository

```bash
git clone https://github.com/YOUR_USERNAME/aws-eks-microservices-platform.git
cd aws-eks-microservices-platform
```

### Step 2: Configure AWS

```bash
# Configure AWS credentials
aws configure

# Verify access
aws sts get-caller-identity
```

### Step 3: Deploy Infrastructure

```bash
cd terraform
terraform init
terraform plan
terraform apply -auto-approve
```

This creates:
- VPC with public/private subnets
- EKS cluster with 3 worker nodes
- RDS PostgreSQL instance
- ElastiCache Redis cluster
- ECR repositories
- IAM roles and policies

### Step 4: Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name eks-microservices-cluster
kubectl get nodes
```

### Step 5: Deploy Microservices

```bash
cd ../k8s
kubectl apply -f namespace.yaml
kubectl apply -f redis/
kubectl apply -f postgres/
kubectl apply -f microservices/
kubectl apply -f ingress/
```

### Step 6: Setup Jenkins

```bash
cd ../jenkins
./setup-jenkins.sh
```

Access Jenkins at: `http://<JENKINS_URL>:8080`

### Step 7: Run CI/CD Pipeline

1. Open Jenkins dashboard
2. Create new pipeline job
3. Point to `Jenkinsfile` in repository
4. Run the pipeline

## 🎯 Microservices

### 1. User Service (Port 3001)
- User registration and authentication
- JWT token generation
- Profile management

**Endpoints:**
- `POST /api/users/register`
- `POST /api/users/login`
- `GET /api/users/profile`

### 2. Product Service (Port 3002)
- Product catalog management
- Search and filtering
- Inventory tracking

**Endpoints:**
- `GET /api/products`
- `GET /api/products/:id`
- `POST /api/products` (admin)

### 3. Order Service (Port 3003)
- Order creation and management
- Order history
- Payment integration

**Endpoints:**
- `POST /api/orders`
- `GET /api/orders/:id`
- `GET /api/orders/user/:userId`

### 4. Notification Service (Port 3004)
- Email notifications
- SMS alerts
- Push notifications

**Endpoints:**
- `POST /api/notifications/email`
- `POST /api/notifications/sms`

### 5. API Gateway (Port 3000)
- Request routing
- Rate limiting
- Authentication middleware

## 🏗️ Infrastructure

### Terraform Modules

```
terraform/
├── main.tf              # Main configuration
├── vpc.tf               # VPC and networking
├── eks.tf               # EKS cluster
├── rds.tf               # PostgreSQL database
├── elasticache.tf       # Redis cache
├── ecr.tf               # Container registry
├── iam.tf               # IAM roles
└── outputs.tf           # Output values
```

### Key Resources

- **EKS Cluster**: 3 t3.medium nodes
- **RDS**: db.t3.micro PostgreSQL 14
- **ElastiCache**: cache.t3.micro Redis
- **VPC**: 3 AZs with public/private subnets

## 🔄 CI/CD Pipeline

### Jenkins Pipeline Stages

1. **Checkout**: Clone repository
2. **Build**: Build Docker images
3. **Test**: Run unit tests
4. **Push**: Push to ECR
5. **Deploy**: Deploy to EKS
6. **Verify**: Health checks

### Pipeline Flow

```
GitHub → Jenkins → Build → ECR → EKS → Production
```

## 📊 Monitoring

- **Prometheus**: Metrics collection
- **Grafana**: Visualization
- **CloudWatch**: AWS native monitoring
- **ELK Stack**: Log aggregation

## 🔐 Security

- IAM roles for service accounts
- Network policies
- Secrets management with AWS Secrets Manager
- TLS/SSL encryption
- Security groups and NACLs

## 📈 Scaling

### Horizontal Pod Autoscaler (HPA)
```yaml
minReplicas: 2
maxReplicas: 10
targetCPUUtilizationPercentage: 70
```

### Cluster Autoscaler
- Automatically scales worker nodes
- Min: 2 nodes
- Max: 10 nodes

## 💰 Cost Estimation

**Monthly AWS Costs (us-east-1):**
- EKS Cluster: $73
- EC2 (3x t3.medium): ~$90
- RDS (db.t3.micro): ~$15
- ElastiCache (cache.t3.micro): ~$12
- Data Transfer: ~$10
- **Total: ~$200/month**

## 🧪 Testing

```bash
# Unit tests
cd microservices/user-service
npm test

# Integration tests
npm run test:integration

# Load testing
cd ../scripts
./load-test.sh
```

## 📚 Documentation

- [Installation Guide](docs/INSTALLATION.md)
- [Architecture Details](docs/ARCHITECTURE.md)
- [API Documentation](docs/API.md)
- [Deployment Guide](docs/DEPLOYMENT.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)

## 🛠️ Useful Commands

```bash
# Check cluster status
kubectl get nodes
kubectl get pods -A

# View logs
kubectl logs -f <pod-name>

# Scale deployment
kubectl scale deployment user-service --replicas=5

# Update image
kubectl set image deployment/user-service user-service=<new-image>

# Port forward for local testing
kubectl port-forward svc/api-gateway 3000:3000
```

## 🔧 Cleanup

```bash
# Delete Kubernetes resources
kubectl delete -f k8s/

# Destroy infrastructure
cd terraform
terraform destroy -auto-approve
```

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request

## 📄 License

MIT License - see [LICENSE](LICENSE) file

## 👤 Author

Production-ready microservices platform for AWS EKS

---

⭐ Star this repository if you find it helpful!
