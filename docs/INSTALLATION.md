# 📚 Complete Installation Guide

This guide will walk you through setting up the entire AWS EKS Microservices Platform from scratch. Perfect for beginners!

## 🎯 What You'll Build

- AWS EKS Kubernetes cluster
- 5 microservices (User, Product, Order, Notification, API Gateway)
- PostgreSQL database
- Redis cache
- Jenkins CI/CD pipeline
- Auto-scaling infrastructure

## ⏱️ Time Required

- **Setup**: 30-45 minutes
- **Deployment**: 15-20 minutes
- **Total**: ~1 hour

---

## 📋 Prerequisites

### 1. AWS Account

1. Go to [aws.amazon.com](https://aws.amazon.com)
2. Click "Create an AWS Account"
3. Follow the signup process
4. **Important**: You'll need a credit card (free tier available)

### 2. Install Required Tools

#### macOS

```bash
# Install Homebrew (if not installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install AWS CLI
brew install awscli

# Install Terraform
brew install terraform

# Install kubectl
brew install kubectl

# Install Docker Desktop
brew install --cask docker

# Verify installations
aws --version
terraform --version
kubectl version --client
docker --version
```

#### Linux (Ubuntu/Debian)

```bash
# AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Terraform
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Docker
sudo apt-get update
sudo apt-get install docker.io
sudo usermod -aG docker $USER
```

#### Windows

1. **AWS CLI**: Download from [aws.amazon.com/cli](https://aws.amazon.com/cli/)
2. **Terraform**: Download from [terraform.io/downloads](https://www.terraform.io/downloads)
3. **kubectl**: Download from [kubernetes.io/docs/tasks/tools/install-kubectl-windows](https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/)
4. **Docker Desktop**: Download from [docker.com](https://www.docker.com/products/docker-desktop)

---

## 🚀 Step-by-Step Deployment

### Step 1: Configure AWS Credentials

```bash
# Run AWS configure
aws configure

# Enter your credentials:
# AWS Access Key ID: [Your Access Key]
# AWS Secret Access Key: [Your Secret Key]
# Default region name: us-east-1
# Default output format: json
```

**How to get AWS credentials:**
1. Log into AWS Console
2. Go to IAM → Users → Your User
3. Security Credentials tab
4. Create Access Key
5. Download and save the credentials

### Step 2: Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/aws-eks-microservices-platform.git
cd aws-eks-microservices-platform
```

### Step 3: Set Database Password

```bash
# Create terraform.tfvars file
cat > terraform/terraform.tfvars << EOF
db_password = "YourSecurePassword123!"
EOF
```

### Step 4: Deploy Infrastructure with Terraform

```bash
cd terraform

# Initialize Terraform
terraform init

# Preview what will be created
terraform plan

# Deploy (takes 15-20 minutes)
terraform apply -auto-approve
```

**What gets created:**
- ✅ VPC with 3 availability zones
- ✅ EKS cluster with 3 worker nodes
- ✅ RDS PostgreSQL database
- ✅ ElastiCache Redis cluster
- ✅ ECR repositories for Docker images
- ✅ IAM roles and security groups

### Step 5: Configure kubectl

```bash
# Get the command from Terraform output
terraform output configure_kubectl

# Or run directly:
aws eks update-kubeconfig --region us-east-1 --name eks-microservices-cluster

# Verify connection
kubectl get nodes
```

You should see 3 nodes in "Ready" status.

### Step 6: Build and Push Docker Images

```bash
cd ..

# Login to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $(aws sts get-caller-identity --query Account --output text).dkr.ecr.us-east-1.amazonaws.com

# Build and push all services
./scripts/build-and-push.sh
```

### Step 7: Deploy to Kubernetes

```bash
cd k8s

# Create namespace
kubectl apply -f namespace.yaml

# Deploy database and cache
kubectl apply -f postgres/
kubectl apply -f redis/

# Wait for databases to be ready
kubectl wait --for=condition=ready pod -l app=postgres -n microservices --timeout=300s
kubectl wait --for=condition=ready pod -l app=redis -n microservices --timeout=300s

# Deploy microservices
kubectl apply -f microservices/

# Deploy ingress
kubectl apply -f ingress/

# Check deployment status
kubectl get pods -n microservices
```

### Step 8: Get Application URL

```bash
# Get the Load Balancer URL
kubectl get ingress -n microservices

# Wait for EXTERNAL-IP to be assigned (takes 2-3 minutes)
# Your application will be available at: http://<EXTERNAL-IP>
```

---

## 🔧 Setup Jenkins CI/CD

### Step 1: Install Jenkins on EC2

```bash
# Launch EC2 instance (t3.medium recommended)
# SSH into the instance

# Install Java
sudo yum update -y
sudo yum install java-11-amazon-corretto -y

# Install Jenkins
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io.key
sudo yum install jenkins -y

# Start Jenkins
sudo systemctl start jenkins
sudo systemctl enable jenkins

# Get initial admin password
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

### Step 2: Configure Jenkins

1. Open browser: `http://<EC2-PUBLIC-IP>:8080`
2. Enter initial admin password
3. Install suggested plugins
4. Create admin user
5. Install additional plugins:
   - Docker Pipeline
   - Kubernetes CLI
   - AWS Steps

### Step 3: Create Jenkins Pipeline

1. New Item → Pipeline
2. Name: "microservices-pipeline"
3. Pipeline script from SCM
4. Repository URL: Your GitHub repo
5. Script Path: `Jenkinsfile`
6. Save and Build

---

## 🧪 Testing the Application

### Test User Service

```bash
# Register a user
curl -X POST http://<LOAD-BALANCER-URL>/api/users/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "john_doe",
    "email": "john@example.com",
    "password": "password123",
    "full_name": "John Doe"
  }'

# Login
curl -X POST http://<LOAD-BALANCER-URL>/api/users/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "password123"
  }'
```

### Test Product Service

```bash
# Create a product
curl -X POST http://<LOAD-BALANCER-URL>/api/products \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Laptop",
    "description": "High-performance laptop",
    "price": 999.99,
    "stock": 50,
    "category": "Electronics"
  }'

# Get all products
curl http://<LOAD-BALANCER-URL>/api/products
```

### Test Order Service

```bash
# Create an order
curl -X POST http://<LOAD-BALANCER-URL>/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": 1,
    "product_id": 1,
    "quantity": 2
  }'
```

---

## 📊 Monitoring

### View Logs

```bash
# View logs for a service
kubectl logs -f deployment/user-service -n microservices

# View all pods
kubectl get pods -n microservices -w
```

### Check Resource Usage

```bash
# Node resources
kubectl top nodes

# Pod resources
kubectl top pods -n microservices
```

---

## 🔄 Making Changes

### Update a Service

1. Make code changes
2. Build new Docker image
3. Push to ECR
4. Update Kubernetes deployment:

```bash
kubectl set image deployment/user-service user-service=<NEW-IMAGE> -n microservices
```

### Scale a Service

```bash
# Scale to 5 replicas
kubectl scale deployment user-service --replicas=5 -n microservices
```

---

## 💰 Cost Management

### Monitor Costs

1. AWS Console → Billing Dashboard
2. Set up billing alerts
3. Use AWS Cost Explorer

### Estimated Monthly Costs

- EKS Cluster: $73
- EC2 Instances (3x t3.medium): ~$90
- RDS (db.t3.micro): ~$15
- ElastiCache: ~$12
- Load Balancer: ~$20
- **Total: ~$210/month**

### Save Money

```bash
# Stop cluster when not in use
terraform destroy -auto-approve

# Or scale down nodes
kubectl scale deployment --all --replicas=1 -n microservices
```

---

## 🧹 Cleanup

### Delete Everything

```bash
# Delete Kubernetes resources
kubectl delete namespace microservices

# Destroy infrastructure
cd terraform
terraform destroy -auto-approve
```

This will delete all AWS resources and stop billing.

---

## 🐛 Troubleshooting

### Pods not starting

```bash
# Check pod status
kubectl describe pod <POD-NAME> -n microservices

# Check logs
kubectl logs <POD-NAME> -n microservices
```

### Can't connect to database

```bash
# Verify database is running
kubectl get pods -n microservices | grep postgres

# Check connection from pod
kubectl exec -it <POD-NAME> -n microservices -- sh
# Inside pod:
nc -zv postgres-service 5432
```

### Terraform errors

```bash
# Clean state
rm -rf .terraform
terraform init

# Check AWS credentials
aws sts get-caller-identity
```

---

## 📚 Next Steps

1. **Add Monitoring**: Install Prometheus and Grafana
2. **Setup SSL**: Add TLS certificates
3. **CI/CD**: Automate deployments with Jenkins
4. **Backup**: Configure automated backups
5. **Security**: Implement network policies

---

## 🆘 Getting Help

- **AWS Documentation**: [docs.aws.amazon.com](https://docs.aws.amazon.com)
- **Kubernetes Docs**: [kubernetes.io/docs](https://kubernetes.io/docs)
- **Terraform Docs**: [terraform.io/docs](https://www.terraform.io/docs)

---

**Congratulations! 🎉 You've deployed a production-grade microservices platform on AWS EKS!**
