# Deploy from Ubuntu EC2 to AWS EKS - Complete Guide

## Architecture
- **Control Machine:** Your Ubuntu EC2 instance (54.92.194.156)
- **Target:** New EKS cluster created by Terraform (managed by AWS)
- **Container Registry:** AWS ECR

---

## STEP 1: Connect to Your Ubuntu EC2 (1 minute)

```bash
ssh -i vaib.pem ec2-user@54.92.194.156
```

---

## STEP 2: Install Required Tools (10 minutes)

### Update system
```bash
sudo yum update -y
# OR if Ubuntu
sudo apt update && sudo apt upgrade -y
```

### Install Docker
```bash
# For Amazon Linux 2
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# For Ubuntu
sudo apt install docker.io -y
sudo systemctl start docker
sudo usermod -aG docker ubuntu

# Apply group changes
newgrp docker
```

### Install AWS CLI
```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
sudo yum install unzip -y  # Amazon Linux
# OR
sudo apt install unzip -y  # Ubuntu

unzip awscliv2.zip
sudo ./aws/install

# Verify
aws --version
```

### Install kubectl
```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/

# Verify
kubectl version --client
```

### Install Terraform
```bash
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Verify
terraform --version
```

### Install Python and pip
```bash
# Amazon Linux 2
sudo yum install python3 python3-pip git -y

# Ubuntu
sudo apt install python3 python3-pip git -y

# Verify
python3 --version
pip3 --version
```

---

## STEP 3: Configure AWS Credentials (2 minutes)

```bash
aws configure
```

**Enter:**
- AWS Access Key ID: [Your Access Key]
- AWS Secret Access Key: [Your Secret Key]
- Default region name: us-east-1
- Default output format: json

**Verify:**
```bash
aws sts get-caller-identity
```

You should see your AWS account ID and user info.

---

## STEP 4: Upload Project Files to EC2 (5 minutes)

### Option A: Upload from your local machine

**On your Windows machine, open PowerShell:**
```powershell
# Navigate to project directory
cd "c:\Users\vapundli\OneDrive - Capgemini\Desktop"

# Upload to EC2 (adjust path to your .pem file)
scp -i "C:\path\to\vaib.pem" -r Devops ec2-user@54.92.194.156:~/
```

### Option B: Create files directly on EC2

**On EC2:**
```bash
mkdir -p ~/Devops/{webapp,k8s,terraform,ansible}
cd ~/Devops
```

Then create each file using `nano` or `vi`:
```bash
nano webapp/app.py
# Paste content, Ctrl+O to save, Ctrl+X to exit
```

### Option C: Use Git (if you have a repository)

**On EC2:**
```bash
cd ~
git clone https://github.com/your-username/your-repo.git Devops
cd Devops
```

---

## STEP 5: Verify Project Files (1 minute)

```bash
cd ~/Devops
ls -la

# Should see:
# webapp/
# k8s/
# terraform/
# ansible/
# Dockerfile
# Jenkinsfile
# README.md
```

---

## STEP 6: Test Application Locally (5 minutes)

```bash
cd ~/Devops/webapp

# Install dependencies
pip3 install -r requirements.txt --break-system-packages

# Run app
python3 app.py
```

**In another terminal (new SSH session):**
```bash
curl http://localhost:5000
curl http://localhost:5000/health
```

**Expected output:**
```json
{"message": "Welcome to DevOps Web App!", "version": "1.0", "environment": "development"}
{"status": "healthy"}
```

**Stop app:** Press Ctrl+C in first terminal

---

## STEP 7: Test Docker Build (5 minutes)

```bash
cd ~/Devops

# Build Docker image
docker build -t webapp:latest .

# Run container
docker run -d -p 5000:5000 --name webapp-test webapp:latest

# Test
curl http://localhost:5000

# Check logs
docker logs webapp-test

# Stop and remove
docker stop webapp-test
docker rm webapp-test
```

---

## STEP 8: Deploy AWS Infrastructure with Terraform (20 minutes)

```bash
cd ~/Devops/terraform

# Initialize Terraform
terraform init

# Review what will be created
terraform plan

# Deploy infrastructure
terraform apply -auto-approve
```

**⏱️ WAIT 15-20 MINUTES for EKS cluster creation**

**When complete, you'll see output:**
```
Outputs:
cluster_endpoint = "https://XXXXX.gr7.us-east-1.eks.amazonaws.com"
cluster_name = "webapp-cluster"
ecr_repository_url = "123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp"
```

**📝 IMPORTANT: Copy the `ecr_repository_url` value!**

Example: `123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp`

---

## STEP 9: Configure kubectl to Access EKS Cluster (2 minutes)

```bash
# Update kubeconfig to connect to new EKS cluster
aws eks update-kubeconfig --name webapp-cluster --region us-east-1

# Verify connection
kubectl get nodes
```

**Expected output:** 2 nodes in "Ready" status

```bash
# Check cluster info
kubectl cluster-info

# Check namespaces
kubectl get namespaces
```

---

## STEP 10: Update Kubernetes Deployment File (2 minutes)

```bash
cd ~/Devops

# Edit deployment file
nano k8s/deployment.yaml
```

**Find line 15:**
```yaml
image: <DOCKER_REGISTRY>/webapp:latest
```

**Replace with YOUR ECR URL from Step 8:**
```yaml
image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**Save:** Ctrl+O, Enter, Ctrl+X

**Verify the change:**
```bash
cat k8s/deployment.yaml | grep image
```

---

## STEP 11: Login to ECR (2 minutes)

```bash
# Get your AWS account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo $AWS_ACCOUNT_ID

# Login to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com
```

**Expected output:** `Login Succeeded`

---

## STEP 12: Build and Push Docker Image to ECR (5 minutes)

```bash
cd ~/Devops

# Get ECR URL from Terraform output
ECR_URL=$(cd terraform && terraform output -raw ecr_repository_url)
echo $ECR_URL

# Build Docker image
docker build -t webapp:latest .

# Tag image for ECR
docker tag webapp:latest ${ECR_URL}:latest

# Push to ECR
docker push ${ECR_URL}:latest
```

**Wait for upload to complete.**

**Verify image in ECR:**
```bash
aws ecr describe-images --repository-name webapp --region us-east-1
```

---

## STEP 13: Deploy Application to EKS (3 minutes)

```bash
cd ~/Devops

# Deploy application
kubectl apply -f k8s/deployment.yaml

# Deploy service (LoadBalancer)
kubectl apply -f k8s/service.yaml

# Check deployment status
kubectl get deployments

# Check pods
kubectl get pods
```

**Wait for pods to show "Running" status (1-2 minutes)**

```bash
# Watch pods until they're running
kubectl get pods --watch
```

Press Ctrl+C when all pods are "Running"

---

## STEP 14: Get Application URL (5 minutes)

```bash
# Check service status
kubectl get svc webapp-service
```

**Look at EXTERNAL-IP column:**
- If `<pending>`: Wait 3-5 minutes for AWS to provision LoadBalancer
- If shows URL: Copy it!

**Keep checking:**
```bash
kubectl get svc webapp-service --watch
```

Press Ctrl+C when EXTERNAL-IP appears.

**Get the LoadBalancer URL:**
```bash
LOAD_BALANCER_URL=$(kubectl get svc webapp-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Application URL: http://${LOAD_BALANCER_URL}"
```

---

## STEP 15: Test Your Application! 🎉

**Test from EC2:**
```bash
# Test main endpoint
curl http://${LOAD_BALANCER_URL}

# Test health endpoint
curl http://${LOAD_BALANCER_URL}/health
```

**Expected output:**
```json
{"message": "Welcome to DevOps Web App!", "version": "1.0", "environment": "production"}
{"status": "healthy"}
```

**Test from your browser:**
```
http://[LOAD_BALANCER_URL]
```

---

## STEP 16: Verify Deployment (5 minutes)

```bash
# Check all Kubernetes resources
kubectl get all

# Check pod logs
kubectl logs -l app=webapp

# Check pod details
kubectl get pods -o wide

# Describe service
kubectl describe svc webapp-service

# Check deployment details
kubectl describe deployment webapp-deployment

# Check events
kubectl get events --sort-by=.metadata.creationTimestamp
```

---

## STEP 17: Test Scaling (Optional)

```bash
# Scale to 3 replicas
kubectl scale deployment webapp-deployment --replicas=3

# Verify
kubectl get pods

# Scale back to 2
kubectl scale deployment webapp-deployment --replicas=2
```

---

## CLEANUP - When Done Testing (10 minutes)

### Step 1: Delete Kubernetes Resources
```bash
cd ~/Devops

# Delete service (removes LoadBalancer)
kubectl delete -f k8s/service.yaml

# Delete deployment
kubectl delete -f k8s/deployment.yaml

# Verify deletion
kubectl get all
```

### Step 2: Destroy AWS Infrastructure
```bash
cd ~/Devops/terraform

# Destroy all resources
terraform destroy -auto-approve
```

**⏱️ Wait 10-15 minutes for cleanup**

### Step 3: Verify Cleanup
```bash
# Check EKS clusters
aws eks list-clusters

# Check ECR repositories
aws ecr describe-repositories
```

---

## TROUBLESHOOTING

### Problem: Permission denied for Docker
```bash
sudo usermod -aG docker $USER
newgrp docker
# Or logout and login again
exit
ssh -i vaib.pem ec2-user@54.92.194.156
```

### Problem: kubectl cannot connect to cluster
```bash
# Re-configure kubectl
aws eks update-kubeconfig --name webapp-cluster --region us-east-1

# Check kubeconfig
cat ~/.kube/config

# Test connection
kubectl get nodes
```

### Problem: Pods stuck in ImagePullBackOff
```bash
# Check if image exists in ECR
aws ecr describe-images --repository-name webapp

# Check pod details
kubectl describe pod [pod-name]

# Verify deployment.yaml has correct ECR URL
cat k8s/deployment.yaml | grep image

# Check if ECR login is valid
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin [ECR-URL]
```

### Problem: LoadBalancer stuck in pending
```bash
# Wait 5-10 minutes
kubectl get svc webapp-service --watch

# Check service events
kubectl describe svc webapp-service

# Check AWS LoadBalancer
aws elbv2 describe-load-balancers --region us-east-1
```

### Problem: Terraform fails
```bash
# Check AWS credentials
aws sts get-caller-identity

# Check Terraform state
cd ~/Devops/terraform
terraform state list

# If needed, destroy and retry
terraform destroy -auto-approve
terraform apply -auto-approve
```

### Problem: Cannot upload files to EC2
```bash
# Check SSH connection
ssh -i vaib.pem ec2-user@54.92.194.156

# Check .pem file permissions (on Windows, ensure file is accessible)
# Try with full path to .pem file
scp -i "C:\full\path\to\vaib.pem" -r Devops ec2-user@54.92.194.156:~/
```

---

## USEFUL COMMANDS

```bash
# Check EC2 resources
free -h              # Memory usage
df -h                # Disk usage
top                  # CPU usage
docker ps            # Running containers
docker images        # Docker images

# Kubernetes commands
kubectl get all                              # All resources
kubectl logs -f [pod-name]                   # Follow logs
kubectl exec -it [pod-name] -- /bin/sh      # Shell into pod
kubectl port-forward svc/webapp-service 8080:80  # Port forward
kubectl rollout restart deployment webapp-deployment  # Restart
kubectl rollout history deployment webapp-deployment  # History
kubectl rollout undo deployment webapp-deployment     # Rollback

# AWS commands
aws eks list-clusters                        # List EKS clusters
aws ecr describe-repositories                # List ECR repos
aws ec2 describe-instances                   # List EC2 instances
aws elbv2 describe-load-balancers           # List LoadBalancers
```

---

## ARCHITECTURE OVERVIEW

```
Your Windows PC
    ↓ (SSH)
Ubuntu EC2 (Control Machine)
    ↓ (Terraform creates)
AWS EKS Cluster (2 EC2 nodes)
    ↓ (Pulls images from)
AWS ECR (Container Registry)
    ↓ (Exposes via)
AWS LoadBalancer
    ↓ (Accessible from)
Internet (Your Browser)
```

---

## COST BREAKDOWN

**AWS Resources Created:**
- EKS Cluster: $0.10/hour (~$72/month)
- 2x EC2 t3.medium nodes: $0.0832/hour each (~$120/month)
- LoadBalancer: $0.025/hour (~$18/month)
- ECR storage: Minimal
- **Your control EC2**: Depends on instance type

**Total: ~$210/month + your EC2 cost**

**⚠️ Remember to run cleanup commands when done!**

---

## COMPLETE CHECKLIST

- [ ] Step 1: Connected to Ubuntu EC2
- [ ] Step 2: Installed all tools (Docker, AWS CLI, kubectl, Terraform, Python)
- [ ] Step 3: Configured AWS credentials
- [ ] Step 4: Uploaded project files to EC2
- [ ] Step 5: Verified project structure
- [ ] Step 6: Tested app locally
- [ ] Step 7: Tested Docker build
- [ ] Step 8: Deployed infrastructure with Terraform (20 min wait)
- [ ] Step 9: Configured kubectl for EKS
- [ ] Step 10: Updated deployment.yaml with ECR URL
- [ ] Step 11: Logged into ECR
- [ ] Step 12: Built and pushed image to ECR
- [ ] Step 13: Deployed to Kubernetes
- [ ] Step 14: Got LoadBalancer URL (5 min wait)
- [ ] Step 15: Tested application successfully
- [ ] Step 16: Verified all components
- [ ] Step 17: Cleanup completed

**Total Time: ~60 minutes (including wait times)**

---

## NEXT STEPS (Optional)

1. **Setup Jenkins on EC2** for automated CI/CD
2. **Add monitoring** with Prometheus & Grafana
3. **Configure auto-scaling** for pods and nodes
4. **Add SSL/TLS** with AWS Certificate Manager
5. **Setup CloudWatch** for logs and metrics
6. **Implement blue-green deployment**

---

**🎉 SUCCESS! You've deployed a complete DevOps application from Ubuntu EC2 to AWS EKS!**
