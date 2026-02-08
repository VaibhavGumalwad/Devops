# Complete Step-by-Step Deployment Guide

## Prerequisites Check

Before starting, ensure you have:
- [ ] AWS Account with admin access
- [ ] AWS Access Key ID and Secret Access Key
- [ ] Docker Desktop installed and running
- [ ] Python 3.9+ installed
- [ ] Git installed (optional)

---

## PHASE 1: LOCAL SETUP & TESTING (15 minutes)

### Step 1: Configure AWS CLI
```bash
aws configure
```
**Enter when prompted:**
- AWS Access Key ID: [Your Access Key]
- AWS Secret Access Key: [Your Secret Key]
- Default region name: us-east-1
- Default output format: json

**Verify:**
```bash
aws sts get-caller-identity
```
You should see your AWS account ID.

---

### Step 2: Test Flask Application Locally
```bash
# Navigate to project directory
cd "c:\Users\vapundli\OneDrive - Capgemini\Desktop\Devops"

# Navigate to webapp folder
cd webapp

# Install dependencies
pip install -r requirements.txt

# Run the application
python app.py
```

**Expected Output:**
```
 * Running on http://0.0.0.0:5000
```

**Test in browser:**
- Open: http://localhost:5000
- You should see: `{"message": "Welcome to DevOps Web App!", "version": "1.0", ...}`
- Test health: http://localhost:5000/health
- You should see: `{"status": "healthy"}`

**Stop the app:** Press `Ctrl+C`

---

### Step 3: Test Docker Build
```bash
# Go back to project root
cd ..

# Build Docker image
docker build -t webapp:latest .

# Verify image created
docker images | findstr webapp

# Run container
docker run -d -p 5000:5000 --name webapp-test webapp:latest

# Test in browser
# Open: http://localhost:5000

# Check logs
docker logs webapp-test

# Stop and remove container
docker stop webapp-test
docker rm webapp-test
```

**Expected:** Application works in Docker container.

---

## PHASE 2: AWS INFRASTRUCTURE DEPLOYMENT (20-25 minutes)

### Step 4: Initialize Terraform
```bash
# Navigate to terraform folder
cd terraform

# Initialize Terraform
terraform init
```

**Expected Output:**
```
Terraform has been successfully initialized!
```

---

### Step 5: Review Terraform Plan
```bash
# Preview what will be created
terraform plan
```

**Review:** You should see resources to be created:
- VPC, Subnets, Internet Gateway
- EKS Cluster
- EKS Node Group
- ECR Repository
- IAM Roles and Policies

---

### Step 6: Deploy AWS Infrastructure
```bash
# Apply Terraform configuration
terraform apply -auto-approve
```

**⏱️ This takes 15-20 minutes. Wait for completion.**

**Expected Output:**
```
Apply complete! Resources: 20 added, 0 changed, 0 destroyed.

Outputs:
cluster_endpoint = "https://XXXXX.gr7.us-east-1.eks.amazonaws.com"
cluster_name = "webapp-cluster"
ecr_repository_url = "123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp"
```

**📝 IMPORTANT: Copy the `ecr_repository_url` value!**

---

### Step 7: Verify Infrastructure
```bash
# Check EKS cluster
aws eks list-clusters

# Check ECR repository
aws ecr describe-repositories
```

---

## PHASE 3: CONFIGURE KUBERNETES (5 minutes)

### Step 8: Configure kubectl
```bash
# Update kubeconfig
aws eks update-kubeconfig --name webapp-cluster --region us-east-1
```

**Expected Output:**
```
Added new context arn:aws:eks:us-east-1:XXXX:cluster/webapp-cluster to C:\Users\vapundli\.kube\config
```

---

### Step 9: Verify Kubernetes Connection
```bash
# Check nodes
kubectl get nodes

# Check namespaces
kubectl get namespaces
```

**Expected:** You should see 2 nodes in "Ready" state.

---

## PHASE 4: UPDATE KUBERNETES MANIFEST (2 minutes)

### Step 10: Update Deployment File

**Open file:** `k8s\deployment.yaml`

**Find line 15:**
```yaml
image: <DOCKER_REGISTRY>/webapp:latest
```

**Replace with your ECR URL from Step 6:**
```yaml
image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**Save the file.**

---

## PHASE 5: BUILD & PUSH DOCKER IMAGE (5 minutes)

### Step 11: Login to ECR
```bash
# Go back to project root
cd ..

# Login to ECR (replace with your account ID)
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com
```

**Expected Output:**
```
Login Succeeded
```

---

### Step 12: Build and Push Image
```bash
# Build image
docker build -t webapp:latest .

# Tag image for ECR (replace with your ECR URL)
docker tag webapp:latest 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest

# Push to ECR
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**Expected:** Image pushed successfully to ECR.

---

## PHASE 6: DEPLOY TO KUBERNETES (5 minutes)

### Step 13: Deploy Application
```bash
# Apply deployment
kubectl apply -f k8s\deployment.yaml

# Apply service
kubectl apply -f k8s\service.yaml
```

**Expected Output:**
```
deployment.apps/webapp-deployment created
service/webapp-service created
```

---

### Step 14: Monitor Deployment
```bash
# Check deployment status
kubectl get deployments

# Check pods
kubectl get pods

# Check service
kubectl get svc webapp-service
```

**Wait for pods to be "Running" (1-2 minutes).**

---

### Step 15: Get Application URL
```bash
# Get LoadBalancer URL
kubectl get svc webapp-service -o wide
```

**Look for EXTERNAL-IP column.**

**⏱️ LoadBalancer creation takes 3-5 minutes.**

**Keep checking:**
```bash
kubectl get svc webapp-service --watch
```

**Press Ctrl+C when EXTERNAL-IP appears.**

---

### Step 16: Access Application
```bash
# Get the URL
kubectl get svc webapp-service -o jsonpath="{.status.loadBalancer.ingress[0].hostname}"
```

**Copy the URL and open in browser:**
```
http://[EXTERNAL-IP-OR-HOSTNAME]
```

**You should see:**
```json
{
  "message": "Welcome to DevOps Web App!",
  "version": "1.0",
  "environment": "production"
}
```

**Test health endpoint:**
```
http://[EXTERNAL-IP-OR-HOSTNAME]/health
```

---

## PHASE 7: VERIFICATION (5 minutes)

### Step 17: Verify Deployment
```bash
# Check all resources
kubectl get all

# Check pod logs
kubectl logs -l app=webapp

# Describe service
kubectl describe svc webapp-service

# Check pod details
kubectl get pods -o wide
```

---

### Step 18: Test Scaling
```bash
# Scale to 3 replicas
kubectl scale deployment webapp-deployment --replicas=3

# Verify
kubectl get pods

# Scale back to 2
kubectl scale deployment webapp-deployment --replicas=2
```

---

## PHASE 8: CLEANUP (10 minutes)

### Step 19: Delete Kubernetes Resources
```bash
# Delete service (removes LoadBalancer)
kubectl delete -f k8s\service.yaml

# Delete deployment
kubectl delete -f k8s\deployment.yaml

# Verify deletion
kubectl get all
```

---

### Step 20: Destroy AWS Infrastructure
```bash
# Navigate to terraform folder
cd terraform

# Destroy all resources
terraform destroy -auto-approve
```

**⏱️ This takes 10-15 minutes.**

**Expected Output:**
```
Destroy complete! Resources: 20 destroyed.
```

---

## TROUBLESHOOTING

### Issue 1: AWS CLI not configured
**Error:** `Unable to locate credentials`
**Fix:** Run `aws configure` again

### Issue 2: Docker not running
**Error:** `Cannot connect to Docker daemon`
**Fix:** Start Docker Desktop

### Issue 3: Pods not starting
**Error:** `ImagePullBackOff`
**Fix:** 
```bash
# Check if image exists in ECR
aws ecr describe-images --repository-name webapp

# Verify deployment.yaml has correct ECR URL
kubectl describe pod [pod-name]
```

### Issue 4: LoadBalancer pending
**Error:** EXTERNAL-IP shows `<pending>`
**Fix:** Wait 5-10 minutes. AWS is provisioning the LoadBalancer.

### Issue 5: Terraform errors
**Error:** `Error creating EKS Cluster`
**Fix:** 
```bash
# Check AWS credentials
aws sts get-caller-identity

# Ensure you have necessary permissions
# Retry: terraform apply
```

---

## QUICK REFERENCE COMMANDS

```bash
# Check cluster status
kubectl cluster-info

# View all resources
kubectl get all

# View logs
kubectl logs -f [pod-name]

# Port forward for local testing
kubectl port-forward svc/webapp-service 8080:80

# Restart deployment
kubectl rollout restart deployment webapp-deployment

# View deployment history
kubectl rollout history deployment webapp-deployment

# Rollback deployment
kubectl rollout undo deployment webapp-deployment
```

---

## COST ESTIMATION

**Approximate AWS costs:**
- EKS Cluster: $0.10/hour ($72/month)
- EC2 Instances (2x t3.medium): $0.0832/hour ($60/month)
- LoadBalancer: $0.025/hour ($18/month)
- **Total: ~$150/month**

**💡 Remember to run `terraform destroy` when done testing!**

---

## SUCCESS CHECKLIST

- [x] AWS CLI configured
- [x] Flask app tested locally
- [x] Docker image built and tested
- [x] Terraform infrastructure deployed
- [x] kubectl configured
- [x] k8s/deployment.yaml updated with ECR URL
- [x] Docker image pushed to ECR
- [x] Application deployed to Kubernetes
- [x] LoadBalancer URL accessible
- [x] Application responding correctly
- [x] Resources cleaned up (terraform destroy)

---

## NEXT STEPS (Optional)

1. **Setup Jenkins CI/CD:**
   - Install Jenkins
   - Configure credentials
   - Create pipeline from Jenkinsfile

2. **Add Monitoring:**
   - Install Prometheus & Grafana
   - Setup CloudWatch logs

3. **Add SSL/TLS:**
   - Configure AWS Certificate Manager
   - Update LoadBalancer with HTTPS

4. **Setup Auto-scaling:**
   - Configure HPA (Horizontal Pod Autoscaler)
   - Setup Cluster Autoscaler

---

**🎉 Congratulations! You've successfully deployed a complete DevOps application on AWS!**
