# DevOps Web App Deployment

Complete CI/CD project with Jenkins, Docker, Kubernetes, Terraform, and Ansible.

## Project Structure
```
.
├── webapp/              # Flask application
├── k8s/                 # Kubernetes manifests
├── terraform/           # Infrastructure as Code
├── ansible/             # Configuration management
├── Dockerfile           # Container definition
└── Jenkinsfile          # CI/CD pipeline
```

## Quick Start

### 1. Test Locally
```bash
cd webapp
pip install -r requirements.txt
python app.py
```

### 2. Build Docker
```bash
docker build -t webapp:latest .
docker run -p 5000:5000 webapp:latest
```

### 3. Deploy Infrastructure
```bash
cd terraform
terraform init
terraform apply -auto-approve
```

### 4. Deploy to Kubernetes
```bash
aws eks update-kubeconfig --name webapp-cluster --region us-east-1
kubectl apply -f k8s/
```

## Full Documentation

See DEPLOYMENT_GUIDE.md for complete step-by-step instructions.

## Cleanup
```bash
kubectl delete -f k8s/
cd terraform
terraform destroy -auto-approve
```
