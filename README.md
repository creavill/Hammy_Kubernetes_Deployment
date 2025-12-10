# 🐷 Henery Hire Tracker - Kubernetes + CircleCI Deployment

Complete Kubernetes deployment setup with CircleCI CI/CD pipeline and IP whitelisting for security.

## 🎯 Overview

This deployment configuration demonstrates:
- ✅ **Dockerized Flask application**
- ✅ **Kubernetes orchestration** (Deployments, Services, Ingress, PVC)
- ✅ **IP whitelisting** for security (only your IP can access)
- ✅ **Static fallback page** for denied access
- ✅ **CircleCI CI/CD pipeline** (test → build → deploy)
- ✅ **Secret management** (K8s Secrets for credentials)
- ✅ **Persistent storage** (for SQLite database)

## 📁 Project Structure

```
henery-k8s-deployment/
├── Dockerfile                    # Container image definition
├── .dockerignore                 # Files to exclude from image
├── setup.sh                      # Automated local deployment
├── README.md                     # This file
│
├── k8s/                          # Kubernetes manifests
│   ├── configmap.yaml            # Non-sensitive configuration
│   ├── secret.yaml.template      # Secret template (not actual secrets)
│   ├── pvc.yaml                  # Persistent storage for database
│   ├── deployment.yaml           # Main application deployment
│   ├── service.yaml              # Service to expose pods
│   ├── ingress.yaml              # Ingress with IP whitelisting
│   ├── fallback-configmap.yaml   # Static HTML for blocked access
│   └── fallback-deployment.yaml  # Nginx for fallback page
│
├── .circleci/
│   └── config.yml                # CI/CD pipeline configuration
│
└── nginx-gateway/
    └── 403.html                  # Static fallback page source
```

## 🚀 Quick Start

### Prerequisites

1. **Local Kubernetes cluster** (choose one):
   - [Minikube](https://minikube.sigs.k8s.io/docs/start/)
   - [Kind](https://kind.sigs.k8s.io/)
   - [Docker Desktop](https://docs.docker.com/desktop/kubernetes/) (enable K8s in settings)

2. **Required tools**:
   ```bash
   kubectl version --client  # Kubernetes CLI
   docker --version          # Docker
   ```

3. **Your Henery project files**:
   - `credentials.json` (Gmail OAuth)
   - `token.json` (Gmail token)
   - `config.yaml` (your personal config)
   - `local_app.py` (application code)
   - `config_loader.py` (config module)
   - `requirements-local.txt` (dependencies)

### Option A: Automated Setup (Recommended)

```bash
# 1. Get your public IP
curl ifconfig.me

# 2. Set your Anthropic API key
export ANTHROPIC_API_KEY="your_key_here"

# 3. Run the setup script
./setup.sh
```

The script will:
- ✅ Verify all prerequisites
- ✅ Detect your public IP (or ask you to enter it)
- ✅ Ask for your Docker registry
- ✅ Create Kubernetes secrets from your files
- ✅ Apply all manifests
- ✅ Wait for deployment to be ready

### Option B: Manual Setup

#### Step 1: Update Configuration Files

```bash
# Get your public IP
MY_IP=$(curl -s ifconfig.me)
echo "Your IP: $MY_IP"

# Update Ingress with your IP
sed -i "s/YOUR_PUBLIC_IP/$MY_IP/g" k8s/ingress.yaml

# Update Deployment with your Docker registry
sed -i "s|YOUR_DOCKER_REGISTRY|docker.io/yourusername|g" k8s/deployment.yaml
```

#### Step 2: Build and Push Docker Image

```bash
# Build the image
docker build -t yourusername/henery-hire-tracker:latest .

# Push to registry
docker push yourusername/henery-hire-tracker:latest
```

#### Step 3: Create Kubernetes Secrets

```bash
# Create secret from your files
kubectl create secret generic henery-secrets \
  --from-literal=ANTHROPIC_API_KEY="your_key_here" \
  --from-file=credentials.json=path/to/credentials.json \
  --from-file=token.json=path/to/token.json \
  --from-file=config.yaml=path/to/config.yaml
```

#### Step 4: Deploy to Kubernetes

```bash
# Apply all manifests
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/fallback-configmap.yaml
kubectl apply -f k8s/pvc.yaml
kubectl apply -f k8s/fallback-deployment.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app=henery --timeout=300s
```

## 🔒 Security Features

### IP Whitelisting

The Ingress is configured to **only allow access from your IP**:

```yaml
nginx.ingress.kubernetes.io/whitelist-source-range: "YOUR_IP/32"
```

**To allow multiple IPs:**
```yaml
nginx.ingress.kubernetes.io/whitelist-source-range: "1.2.3.4/32,5.6.7.8/32"
```

### Static Fallback Page

Users from other IPs see a professional static page explaining:
- ✅ Application is running
- ✅ Access is restricted for security
- ✅ Tech stack demonstration
- ✅ Contact information

### Secret Management

Sensitive data is stored in Kubernetes Secrets:
- ✅ Anthropic API key
- ✅ Gmail OAuth credentials
- ✅ Personal configuration

**Secrets are:**
- ❌ Never committed to git
- ✅ Encrypted at rest (if cluster configured)
- ✅ Mounted as read-only files
- ✅ Only accessible to authorized pods

## 🔄 CircleCI CI/CD Pipeline

### Pipeline Flow

```
Commit to GitHub
    ↓
Run Tests (syntax check, file validation)
    ↓
Build Docker Image (tag with SHA, branch, latest)
    ↓
Push to Docker Registry
    ↓
Deploy to Kubernetes (update image, rollout)
    ↓
Verify Deployment
```

### Setup CircleCI

1. **Connect your GitHub repo** to CircleCI

2. **Add environment variables** in CircleCI Project Settings:
   ```
   DOCKER_USERNAME=your_dockerhub_username
   DOCKER_PASSWORD=your_dockerhub_password
   DOCKER_REGISTRY=docker.io
   KUBE_CONFIG=<base64_encoded_kubeconfig>
   ```

3. **Get your kubeconfig** (base64 encoded):
   ```bash
   cat ~/.kube/config | base64 -w 0
   ```

4. **Push to main branch** to trigger deployment:
   ```bash
   git add .
   git commit -m "Deploy Henery to K8s"
   git push origin main
   ```

### Pipeline Features

- ✅ **Automatic testing** on every commit
- ✅ **Docker builds** on main/develop branches
- ✅ **Multi-tag images** (latest, SHA, branch name)
- ✅ **Kubernetes deployment** only on main
- ✅ **Rollout verification** (wait for healthy pods)
- ✅ **Nightly health checks** (optional)

## 📊 Monitoring & Management

### Check Deployment Status

```bash
# Overview
kubectl get all -l app=henery

# Detailed pod status
kubectl get pods -l app=henery -o wide

# View logs
kubectl logs -l app=henery -f

# Check Ingress
kubectl get ingress henery-ingress

# Describe pod (troubleshooting)
kubectl describe pod -l app=henery
```

### Access the Application

```bash
# Get Ingress IP
kubectl get ingress henery-ingress

# For local clusters, add to /etc/hosts
echo "<INGRESS_IP> henery.yourdomain.com" | sudo tee -a /etc/hosts

# Test access
curl -I http://henery.yourdomain.com
```

### Common Operations

```bash
# Restart deployment
kubectl rollout restart deployment/henery-app

# Scale replicas (not recommended for SQLite)
kubectl scale deployment/henery-app --replicas=1

# Update image manually
kubectl set image deployment/henery-app \
  henery-app=yourusername/henery-hire-tracker:new-tag

# Shell into pod
kubectl exec -it deployment/henery-app -- sh

# View secrets (base64 encoded)
kubectl get secret henery-secrets -o yaml
```

## 🎤 Interview Talking Points

### Kubernetes Concepts Demonstrated

1. **Deployments**: Rolling updates, health checks, resource limits
2. **Services**: ClusterIP with session affinity (SQLite consistency)
3. **Ingress**: Nginx ingress controller with IP whitelisting
4. **ConfigMaps**: Non-sensitive configuration
5. **Secrets**: Sensitive data (API keys, OAuth tokens)
6. **PVC**: Persistent storage for database
7. **Multi-container Pods**: Main app + fallback service

### CircleCI Concepts Demonstrated

1. **Orbs**: Reusable configuration (docker, kubernetes)
2. **Jobs**: Test, build, deploy stages
3. **Workflows**: Sequential job execution with filters
4. **Contexts**: Shared environment variables
5. **Caching**: Dependency caching for faster builds
6. **Remote Docker**: Docker-in-Docker for image builds

### Security Concepts Demonstrated

1. **Network Security**: IP whitelisting at ingress level
2. **Secret Management**: K8s Secrets for credentials
3. **Least Privilege**: Read-only secret mounts
4. **Non-root Containers**: Security context with user 1000
5. **Image Scanning**: (Can add Trivy/Snyk to pipeline)

## 🐛 Troubleshooting

### Pod Not Starting

```bash
# Check pod events
kubectl describe pod -l app=henery

# View logs
kubectl logs -l app=henery

# Common issues:
# - Missing secrets: kubectl get secret henery-secrets
# - Image pull errors: Check DOCKER_REGISTRY in deployment
# - Volume issues: kubectl get pvc
```

### Can't Access Application

```bash
# 1. Check Ingress IP
kubectl get ingress henery-ingress

# 2. Verify your IP is whitelisted
# Edit ingress.yaml and reapply

# 3. Check if Ingress controller is running
kubectl get pods -n ingress-nginx

# 4. Test from whitelisted IP
curl -v http://<INGRESS_IP>
```

### CircleCI Build Failing

```bash
# 1. Check Docker registry credentials
# Verify DOCKER_USERNAME and DOCKER_PASSWORD in CircleCI

# 2. Check kubeconfig
# Verify KUBE_CONFIG is correctly base64 encoded

# 3. Review build logs in CircleCI dashboard
```

### Database Issues

```bash
# Check PVC status
kubectl get pvc henery-data

# Check volume mounting
kubectl describe pod -l app=henery | grep -A 5 "Mounts"

# Exec into pod and check database
kubectl exec -it deployment/henery-app -- ls -la /app/data
```

## 📚 Additional Resources

- [Kubernetes Documentation](https://kubernetes.io/docs/home/)
- [CircleCI Documentation](https://circleci.com/docs/)
- [Nginx Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)

## 🎯 Next Steps

After getting this running:

1. **Add monitoring**: Prometheus + Grafana
2. **Add logging**: EFK/ELK stack
3. **Enable HTTPS**: cert-manager + Let's Encrypt
4. **Add autoscaling**: HPA (if moving to PostgreSQL)
5. **Add testing**: Helm chart tests, integration tests
6. **Multi-environment**: dev/staging/prod namespaces

## 📧 Questions?

For interview demonstrations or questions about this deployment:
- Review the comments in each YAML file
- Check CircleCI dashboard for pipeline status
- Use `kubectl describe` for detailed resource information

---

**Good luck with your interview! 🚀**
# Hammy_Kubernetes_Deployment
# Hammy_Kubernetes_Deployment
