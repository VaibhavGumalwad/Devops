# DevOps Deployment Guide

## Prerequisites Installation

### 1. AWS CLI
**Windows:** Download from https://awscli.amazonaws.com/AWSCLIV2.msi
**Linux:** curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && unzip awscliv2.zip && sudo ./aws/install

Configure: aws configure

### 2. Docker
**Windows:** Download Docker Desktop from https://www.docker.com/products/docker-desktop
**Linux:** curl -fsSL https://get.docker.com -o get-docker.sh && sudo sh get-docker.sh

### 3. kubectl
**Windows:** choco install kubernetes-cli
**Linux:** curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" && sudo install kubectl /usr/local/bin/

### 4. Terraform
**Windows:** choco install terraform
**Linux:** wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip && unzip terraform_1.6.0_linux_amd64.zip && sudo mv terraform /usr/local/bin/

### 5. Ansible
**Windows:** Install WSL first, then: sudo apt update && sudo apt install ansible -y
**Linux:** sudo apt update && sudo apt install ansible -y

### 6. Jenkins
**Windows:** choco install jenkins
**Linux:** wget -q -O - https://pkg.jenkins.io/debian-stable/jenkins.io.key | sudo apt-key add - && sudo sh -c 'echo deb https://pkg.jenkins.io/debian-stable binary/ > /etc/apt/sources.list.d/jenkins.list' && sudo apt update && sudo apt install jenkins -y

## Deployment Steps

### Phase 1: Local Testing

**Step 1: Test Flask App**
```bash
cd webapp
pip install -r requirements.txt
python app.py
```
Visit http://localhost:5000

**Step 2: Test Docker**
```bash
docker build -t webapp:latest .
docker run -d -p 5000:5000 --name webapp webapp:latest
docker stop webapp && docker rm webapp
```

### Phase 2: AWS Infrastructure

**Step 3: Initialize Terraform**
```bash
cd terraform
terraform init
terraform validate
terraform plan
```

**Step 4: Create Infrastructure**
```bash
terraform apply -auto-approve
```
Takes 15-20 minutes. Note the outputs.

**Step 5: Configure kubectl**
```bash
aws eks update-kubeconfig --name webapp-cluster --region us-east-1
kubectl get nodes
```

### Phase 3: Manual Deployment

**Step 6: Push to ECR**
```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com
docker build -t webapp:latest .
docker tag webapp:latest <ECR_URL>:latest
docker push <ECR_URL>:latest
```

**Step 7: Update K8s Manifests**
Edit k8s/deployment.yaml and replace <DOCKER_REGISTRY> with your ECR URL

**Step 8: Deploy to Kubernetes**
```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl get svc webapp-service
```

**Step 9: Access Application**
```bash
kubectl get svc webapp-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### Phase 4: Ansible Deployment

**Step 10: Deploy with Ansible**
```bash
cd ansible
ansible-playbook -i inventory playbook.yaml -e "cluster_name=webapp-cluster" -e "aws_region=us-east-1"
```

### Phase 5: Jenkins CI/CD

**Step 11: Configure Jenkins**
- Access http://localhost:8080
- Get password: type "C:\Program Files\Jenkins\secrets\initialAdminPassword" (Windows)
- Install plugins: Docker Pipeline, Kubernetes CLI, AWS Steps, Ansible

**Step 12: Add Credentials**
- Manage Jenkins → Manage Credentials
- Add AWS credentials (ID: aws-credentials)
- Add ECR URL (ID: ecr-registry-url)

**Step 13: Create Pipeline**
- New Item → Pipeline
- Name: webapp-deployment
- Pipeline script from SCM
- Point to Jenkinsfile

**Step 14: Run Pipeline**
Click "Build Now"

## Verification

```bash
kubectl get pods -l app=webapp
kubectl logs -l app=webapp
kubectl get svc webapp-service
```

## Cleanup

```bash
kubectl delete -f k8s/
cd terraform
terraform destroy -auto-approve
```

## Troubleshooting

**AWS Auth Error:** aws configure && aws sts get-caller-identity
**Docker Fails:** docker system prune -a
**kubectl Error:** aws eks update-kubeconfig --name webapp-cluster --region us-east-1
**Pods Not Starting:** kubectl describe pod <pod-name>

## Quick Commands

```bash
kubectl get all
kubectl port-forward svc/webapp-service 8080:80
kubectl scale deployment webapp-deployment --replicas=3
kubectl rollout undo deployment/webapp-deployment
```
