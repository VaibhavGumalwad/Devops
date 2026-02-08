# Manual Deployment Guide (Without Jenkins)

## Complete Step-by-Step Process

---

## STEP 1: Configure AWS CLI (2 minutes)

Open Command Prompt or PowerShell:

```bash
aws configure
```

**Enter:**
- AWS Access Key ID: [Paste your access key]
- AWS Secret Access Key: [Paste your secret key]
- Default region name: us-east-1
- Default output format: json

**Verify it works:**
```bash
aws sts get-caller-identity
```

You should see your AWS account details.

---

## STEP 2: Test Application Locally (5 minutes)

```bash
# Navigate to project
cd "c:\Users\vapundli\OneDrive - Capgemini\Desktop\Devops"

# Go to webapp folder
cd webapp

# Install dependencies
pip install -r requirements.txt

# Run app
python app.py
```

**Open browser:** http://localhost:5000

You should see: `{"message": "Welcome to DevOps Web App!", ...}`

**Stop app:** Press Ctrl+C

```bash
# Go back to project root
cd ..
```

---

## STEP 3: Test Docker (5 minutes)

**Make sure Docker Desktop is running!**

```bash
# Build Docker image
docker build -t webapp:latest .

# Run container
docker run -d -p 5000:5000 --name webapp-test webapp:latest

# Test in browser
# Open: http://localhost:5000

# Stop and remove
docker stop webapp-test
docker rm webapp-test
```

---

## STEP 4: Deploy AWS Infrastructure (20 minutes)

```bash
# Go to terraform folder
cd terraform

# Initialize Terraform
terraform init

# Deploy infrastructure
terraform apply -auto-approve
```

**⏱️ WAIT 15-20 MINUTES for completion.**

**When done, you'll see output like:**
```
Outputs:
cluster_endpoint = "https://XXXXX.gr7.us-east-1.eks.amazonaws.com"
cluster_name = "webapp-cluster"
ecr_repository_url = "123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp"
```

**📝 COPY the ecr_repository_url value!**

Example: `123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp`

---

## STEP 5: Configure kubectl (2 minutes)

```bash
# Update kubeconfig
aws eks update-kubeconfig --name webapp-cluster --region us-east-1

# Verify connection
kubectl get nodes
```

You should see 2 nodes in "Ready" status.

---

## STEP 6: Update Kubernetes Deployment File (1 minute)

**Open file:** `c:\Users\vapundli\OneDrive - Capgemini\Desktop\Devops\k8s\deployment.yaml`

**Find line 15:**
```yaml
image: <DOCKER_REGISTRY>/webapp:latest
```

**Replace with YOUR ECR URL from Step 4:**
```yaml
image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**SAVE the file!**

---

## STEP 7: Login to ECR (2 minutes)

```bash
# Go back to project root
cd ..

# Login to ECR (replace with YOUR ECR URL)
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com
```

**Expected:** `Login Succeeded`

---

## STEP 8: Build and Push Docker Image (5 minutes)

```bash
# Build image
docker build -t webapp:latest .

# Tag for ECR (replace with YOUR ECR URL)
docker tag webapp:latest 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest

# Push to ECR (replace with YOUR ECR URL)
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/webapp:latest
```

**Wait for upload to complete.**

---

## STEP 9: Deploy to Kubernetes (3 minutes)

```bash
# Deploy application
kubectl apply -f k8s\deployment.yaml

# Deploy service
kubectl apply -f k8s\service.yaml

# Check status
kubectl get pods
```

**Wait for pods to show "Running" status (1-2 minutes).**

---

## STEP 10: Get Application URL (5 minutes)

```bash
# Check service status
kubectl get svc webapp-service
```

**Look at EXTERNAL-IP column:**
- If it shows `<pending>`: Wait 3-5 minutes
- If it shows a URL: Copy it!

**Keep checking:**
```bash
kubectl get svc webapp-service --watch
```

Press Ctrl+C when EXTERNAL-IP appears.

**Get the URL:**
```bash
kubectl get svc webapp-service -o jsonpath="{.status.loadBalancer.ingress[0].hostname}"
```

---

## STEP 11: Access Your Application! 🎉

**Copy the URL from Step 10 and open in browser:**

```
http://[YOUR-LOADBALANCER-URL]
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
http://[YOUR-LOADBALANCER-URL]/health
```

**You should see:**
```json
{
  "status": "healthy"
}
```

---

## STEP 12: Verify Everything Works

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

## CLEANUP (When you're done testing)

### Delete Kubernetes Resources
```bash
kubectl delete -f k8s\service.yaml
kubectl delete -f k8s\deployment.yaml
```

### Destroy AWS Infrastructure
```bash
cd terraform
terraform destroy -auto-approve
```

**⏱️ Wait 10-15 minutes for cleanup.**

---

## TROUBLESHOOTING

### Problem: "aws: command not found"
**Solution:** Install AWS CLI from https://awscli.amazonaws.com/AWSCLIV2.msi

### Problem: "docker: command not found"
**Solution:** Start Docker Desktop

### Problem: Pods stuck in "ImagePullBackOff"
**Solution:** 
1. Check if you updated k8s/deployment.yaml with correct ECR URL
2. Verify image exists: `aws ecr describe-images --repository-name webapp`
3. Check pod details: `kubectl describe pod [pod-name]`

### Problem: EXTERNAL-IP stuck on "<pending>"
**Solution:** Wait 5-10 minutes. AWS is creating the LoadBalancer.

### Problem: "error: You must be logged in to the server"
**Solution:** Run: `aws eks update-kubeconfig --name webapp-cluster --region us-east-1`

### Problem: Terraform fails
**Solution:** 
1. Check AWS credentials: `aws sts get-caller-identity`
2. Ensure you have admin permissions
3. Try again: `terraform apply -auto-approve`

---

## QUICK COMMAND REFERENCE

```bash
# Check cluster
kubectl cluster-info

# View all resources
kubectl get all

# View logs
kubectl logs -l app=webapp

# Scale deployment
kubectl scale deployment webapp-deployment --replicas=3

# Restart deployment
kubectl rollout restart deployment webapp-deployment

# Port forward for local testing
kubectl port-forward svc/webapp-service 8080:80
# Then access: http://localhost:8080
```

---

## SUMMARY CHECKLIST

- [ ] Step 1: AWS CLI configured
- [ ] Step 2: App tested locally
- [ ] Step 3: Docker tested
- [ ] Step 4: Infrastructure deployed (20 min wait)
- [ ] Step 5: kubectl configured
- [ ] Step 6: deployment.yaml updated with ECR URL
- [ ] Step 7: Logged into ECR
- [ ] Step 8: Image pushed to ECR
- [ ] Step 9: Deployed to Kubernetes
- [ ] Step 10: Got LoadBalancer URL (5 min wait)
- [ ] Step 11: Application accessible in browser
- [ ] Step 12: Verified everything works

**Total Time: ~50 minutes (including wait times)**

---

## COST WARNING ⚠️

**AWS charges approximately $0.10/hour (~$72/month) for the EKS cluster.**

**Remember to run cleanup commands when done testing!**

```bash
kubectl delete -f k8s\
cd terraform
terraform destroy -auto-approve
```

---

**🎉 SUCCESS! Your DevOps application is now running on AWS!**
