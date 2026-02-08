pipeline {
    agent any
    
    environment {
        AWS_REGION = 'us-east-1'
        CLUSTER_NAME = 'webapp-cluster'
        ECR_REGISTRY = credentials('ecr-registry-url')
        AWS_CREDENTIALS = credentials('aws-credentials')
    }
    
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Build Docker Image') {
            steps {
                script {
                    sh """
                        docker build -t webapp:${BUILD_NUMBER} .
                        docker tag webapp:${BUILD_NUMBER} ${ECR_REGISTRY}/webapp:${BUILD_NUMBER}
                        docker tag webapp:${BUILD_NUMBER} ${ECR_REGISTRY}/webapp:latest
                    """
                }
            }
        }
        
        stage('Push to ECR') {
            steps {
                script {
                    sh """
                        aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}
                        docker push ${ECR_REGISTRY}/webapp:${BUILD_NUMBER}
                        docker push ${ECR_REGISTRY}/webapp:latest
                    """
                }
            }
        }
        
        stage('Deploy with Ansible') {
            steps {
                script {
                    sh """
                        cd ansible
                        ansible-playbook -i inventory playbook.yaml \
                            -e "cluster_name=${CLUSTER_NAME}" \
                            -e "aws_region=${AWS_REGION}" \
                            -e "BUILD_NUMBER=${BUILD_NUMBER}"
                    """
                }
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
