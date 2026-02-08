# Complete Deployment Guide for Ubuntu EC2

## Prerequisites
- Ubuntu EC2 instance (t2.medium or larger recommended)
- SSH access to EC2
- AWS credentials (Access Key & Secret Key)

---

## STEP 1: Connect to EC2 and Install Prerequisites (10 minutes)

### Connect to your EC2
```bash
ssh -i your-key.pem ubuntu@your-ec2-ip
```

### Update system
```bash
sudo apt update
sudo apt upgrade -y
```

### Install AWS CLI
```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
sudo apt install unzip -y
unzip awscliv2.zip
sudo ./aws/install
aws --version
```

### Install Docker
```bash
sudo apt install docker.io -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ubuntu
newgrp docker
docker --version
```

### Install kubectl
```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client
```

### Install Terraform
```bash
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/
terraform --version
```

### Install Python and pip
```bash
sudo apt install python3 python3-pip -y
python3 --version
pip3 --version
```

### Install Git
```bash
sudo apt install git -y
```

---

## STEP 2: Configure AWS CLI (2 minutes)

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

---

## STEP 3: Clone/Upload Project Files (5 minutes)

### Option A: Upload from local machine
```bash
# On your local machine
scp -i your-key.pem -r "c:\Users\vapundli\OneDrive - Capgemini\Desktop\Devops" ubuntu@your-ec2-ip:~/
```

### Option B: Create files directly on EC2
```bash
# Create project structure
mkdir -p ~/Devops/{webapp,k8s,terraform,ansible}
cd ~/Devops
```

Then create all files using the content from your local project.

### Option C: Use Git (if you have a repository)
```bash
cd ~
git clone your-repo-url Devops
cd Devops
```

---

## STEP 4: Test Application Locally (5 minutes)

```bash
cd ~/Devops/webapp

# Install dependencies
pip3 install -r requirements.txt --break-system-packages

# Run app
python3 app.py
```

**Test from another terminal:**
```bash
curl http://localhost:5000
curl http://localhost:5000/health
```

**Stop app:** Press Ctrl+C

---

## STEP 5: Test Docker (5 minutes)

```bash
cd ~/Devops

# Build image
docker build -t webapp:latest .

# Run container
docker run -d -p 5000:5000 --name webapp-test webapp:latest

# Test
curl http://localhost:5000

# Stop and remove
docker stop webapp-test
docker rm webapp-test
```

---

## STEP 6: Deploy AWS Infrastructure (20 minutes)

```bash
cd ~/Devops/terraform

# Initialize Terraform
terraform init

# Deploy infrastructure
terraform apply -auto-approve
```

**⏱️ WAIT 15-20 MINUTES**

**When done, copy the ECR URL from output:**
```
ecr_repository_url = "123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp"
```

**Save this URL - you'll need it!**

---

## STEP 7: Configure kubectl (2 minutes)

```bash
# Update kubeconfig
aws eks update-kubeconfig --name webapp-cluster --region us-east-1

# Verify
kubectl get nodes
```

You should see 2 nodes in "Ready" status.

---

## STEP 8: Update Kubernetes Deployment File (1 minute)

```bash
cd ~/Devops

# Edit deployment file
nano k8s/deployment.yaml
```

**Find line 15:**
```yaml
image: <DOCKER_REGISTRY>/webapp:latest
```

**Replace with YOUR ECR URL:**
```yaml
image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**Save:** Ctrl+O, Enter, Ctrl+X

---

## STEP 9: Login to ECR (2 minutes)

```bash
# Login to ECR (replace with YOUR ECR URL)
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com
```

**Expected:** `Login Succeeded`

---

## STEP 10: Build and Push Docker Image (5 minutes)

```bash
cd ~/Devops

# Build image
docker build -t webapp:latest .

# Tag for ECR (replace with YOUR ECR URL)
docker tag webapp:latest 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest

# Push to ECR (replace with YOUR ECR URL)
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

---

## STEP 11: Deploy to Kubernetes (3 minutes)

```bash
# Deploy application
kubectl apply -f k8s/deployment.yaml

# Deploy service
kubectl apply -f k8s/service.yaml

# Check status
kubectl get pods
```

**Wait for pods to show "Running" status (1-2 minutes)**

---

## STEP 12: Get Application URL (5 minutes)

```bash
# Check service status
kubectl get svc webapp-service
```

**If EXTERNAL-IP shows `<pending>`, wait 3-5 minutes:**
```bash
kubectl get svc webapp-service --watch
```

Press Ctrl+C when EXTERNAL-IP appears.

**Get the URL:**
```bash
kubectl get svc webapp-service -o jsonpath="{.status.loadBalancer.ingress[0].hostname}"
echo
```

---

## STEP 13: Access Your Application! 🎉

**Copy the URL and test:**
```bash
# Test from EC2
curl http://[YOUR-LOADBALANCER-URL]
curl http://[YOUR-LOADBALANCER-URL]/health
```

**Or open in your browser:**
```
http://[YOUR-LOADBALANCER-URL]
```

---

## STEP 14: Verify Everything

```bash
# Check all resources
kubectl get all

# Check pod logs
kubectl logs -l app=webapp

# Check pod details
kubectl get pods -o wide

# Describe service
kubectl describe svc webapp-service
```

---

## CLEANUP (When done testing)

### Delete Kubernetes Resources
```bash
kubectl delete -f k8s/service.yaml
kubectl delete -f k8s/deployment.yaml
```

### Destroy AWS Infrastructure
```bash
cd ~/Devops/terraform
terraform destroy -auto-approve
```

**⏱️ Wait 10-15 minutes**

---

## TROUBLESHOOTING

### Problem: Permission denied for Docker
```bash
sudo usermod -aG docker ubuntu
newgrp docker
# Or logout and login again
```

### Problem: kubectl command not found
```bash
# Check installation
which kubectl
# If not found, reinstall
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install kubectl /usr/local/bin/
```

### Problem: Terraform command not found
```bash
# Check PATH
echo $PATH
# Add to PATH
export PATH=$PATH:/usr/local/bin
# Or reinstall
```

### Problem: Pods stuck in ImagePullBackOff
```bash
# Check if image exists
aws ecr describe-images --repository-name webapp

# Check pod details
kubectl describe pod [pod-name]

# Verify deployment.yaml has correct ECR URL
cat k8s/deployment.yaml | grep image
```

### Problem: Cannot connect to Docker daemon
```bash
sudo systemctl start docker
sudo systemctl status docker
```

---

## USEFUL COMMANDS

```bash
# Check cluster info
kubectl cluster-info

# View all resources
kubectl get all

# View logs
kubectl logs -l app=webapp -f

# Scale deployment
kubectl scale deployment webapp-deployment --replicas=3

# Restart deployment
kubectl rollout restart deployment webapp-deployment

# Check EC2 instance resources
htop  # Install: sudo apt install htop
df -h
free -h
```

---

## EC2 INSTANCE RECOMMENDATIONS

**Minimum:**
- Instance Type: t2.medium (2 vCPU, 4GB RAM)
- Storage: 20GB
- Security Group: Allow SSH (22), HTTP (80), Custom TCP (5000)

**Recommended:**
- Instance Type: t2.large (2 vCPU, 8GB RAM)
- Storage: 30GB

---

## SUMMARY CHECKLIST

- [ ] Step 1: All tools installed (AWS CLI, Docker, kubectl, Terraform, Python)
- [ ] Step 2: AWS CLI configured
- [ ] Step 3: Project files uploaded/created
- [ ] Step 4: App tested locally
- [ ] Step 5: Docker tested
- [ ] Step 6: Infrastructure deployed (20 min wait)
- [ ] Step 7: kubectl configured
- [ ] Step 8: deployment.yaml updated with ECR URL
- [ ] Step 9: Logged into ECR
- [ ] Step 10: Image pushed to ECR
- [ ] Step 11: Deployed to Kubernetes
- [ ] Step 12: Got LoadBalancer URL (5 min wait)
- [ ] Step 13: Application accessible
- [ ] Step 14: Verified everything works

**Total Time: ~60 minutes (including wait times)**

---

## COST WARNING ⚠️

**AWS charges:**
- EKS Cluster: ~$0.10/hour (~$72/month)
- EC2 Nodes: ~$0.08/hour (~$60/month)
- LoadBalancer: ~$0.025/hour (~$18/month)
- Your EC2 instance: Varies by type

**Total: ~$150/month + EC2 instance cost**

**Remember to cleanup when done!**

---

**🎉 SUCCESS! Your DevOps application is running on AWS from Ubuntu EC2!**
