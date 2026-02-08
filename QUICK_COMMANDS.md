# Quick Command Reference for Ubuntu EC2

## Install Dependencies
```bash
cd ~/Devops/webapp
pip3 install -r requirements.txt --break-system-packages
```

## Run Application Locally
```bash
python3 app.py
```

## Test Application
```bash
# In another terminal
curl http://localhost:5000
curl http://localhost:5000/health
```

## Build Docker Image
```bash
cd ~/Devops
docker build -t webapp:latest .
```

## Run Docker Container
```bash
docker run -d -p 5000:5000 --name webapp-test webapp:latest
curl http://localhost:5000
docker stop webapp-test
docker rm webapp-test
```

## Deploy Infrastructure
```bash
cd ~/Devops/terraform
terraform init
terraform apply -auto-approve
```

## Configure kubectl
```bash
aws eks update-kubeconfig --name webapp-cluster --region us-east-1
kubectl get nodes
```

## Update Deployment File
```bash
nano k8s/deployment.yaml
# Change line 15: image: <YOUR-ECR-URL>/webapp:latest
```

## Login to ECR
```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <YOUR-ECR-URL>
```

## Build and Push to ECR
```bash
docker build -t webapp:latest .
docker tag webapp:latest <YOUR-ECR-URL>:latest
docker push <YOUR-ECR-URL>:latest
```

## Deploy to Kubernetes
```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl get pods
kubectl get svc webapp-service --watch
```

## Get Application URL
```bash
kubectl get svc webapp-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
echo
```

## Test Application
```bash
curl http://<LOADBALANCER-URL>
```

## Cleanup
```bash
kubectl delete -f k8s/service.yaml
kubectl delete -f k8s/deployment.yaml
cd ~/Devops/terraform
terraform destroy -auto-approve
```

## Useful Commands
```bash
# Check pods
kubectl get pods

# Check logs
kubectl logs -l app=webapp

# Check all resources
kubectl get all

# Describe pod
kubectl describe pod <pod-name>

# Scale deployment
kubectl scale deployment webapp-deployment --replicas=3

# Restart deployment
kubectl rollout restart deployment webapp-deployment
```
