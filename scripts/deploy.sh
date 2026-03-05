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
