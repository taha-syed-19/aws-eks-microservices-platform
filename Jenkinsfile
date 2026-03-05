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
