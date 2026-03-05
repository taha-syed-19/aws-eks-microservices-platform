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
