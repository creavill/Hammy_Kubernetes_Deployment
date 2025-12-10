# 🚀 Kubernetes + CircleCI Quick Reference

## Essential kubectl Commands

### Deployment Management
```bash
# Get all resources
kubectl get all -l app=henery

# Check deployment status
kubectl get deployment henery-app
kubectl describe deployment henery-app

# Restart deployment
kubectl rollout restart deployment/henery-app

# Check rollout status
kubectl rollout status deployment/henery-app

# View rollout history
kubectl rollout history deployment/henery-app

# Rollback to previous version
kubectl rollout undo deployment/henery-app
```

### Pod Management
```bash
# List pods
kubectl get pods -l app=henery
kubectl get pods -l app=henery -o wide

# Describe pod (detailed info)
kubectl describe pod -l app=henery

# View logs
kubectl logs -l app=henery
kubectl logs -l app=henery -f  # Follow
kubectl logs -l app=henery --tail=100  # Last 100 lines
kubectl logs -l app=henery --previous  # Previous crashed pod

# Execute commands in pod
kubectl exec -it deployment/henery-app -- sh
kubectl exec -it deployment/henery-app -- ls -la /app/data
kubectl exec -it deployment/henery-app -- cat /app/config.yaml

# Port forward to local machine
kubectl port-forward deployment/henery-app 5000:5000
```

### Secrets & ConfigMaps
```bash
# View secrets (names only)
kubectl get secrets

# Describe secret (no values shown)
kubectl describe secret henery-secrets

# View secret content (base64 encoded)
kubectl get secret henery-secrets -o yaml

# Decode secret value
kubectl get secret henery-secrets -o jsonpath='{.data.ANTHROPIC_API_KEY}' | base64 -d

# View ConfigMap
kubectl get configmap henery-config -o yaml

# Edit secret/configmap
kubectl edit secret henery-secrets
kubectl edit configmap henery-config
```

### Storage
```bash
# List PVCs
kubectl get pvc

# Describe PVC
kubectl describe pvc henery-data

# Check PV
kubectl get pv
```

### Services & Networking
```bash
# List services
kubectl get svc

# Describe service
kubectl describe svc henery-service

# Get Ingress details
kubectl get ingress henery-ingress
kubectl describe ingress henery-ingress

# Test service connectivity (from another pod)
kubectl run -it --rm debug --image=busybox --restart=Never -- wget -O- http://henery-service
```

### Troubleshooting
```bash
# Check events
kubectl get events --sort-by=.metadata.creationTimestamp

# Check pod events
kubectl describe pod -l app=henery | grep -A 10 Events

# Check resource usage
kubectl top nodes
kubectl top pods

# Debug networking
kubectl run -it --rm debug --image=nicolaka/netshoot --restart=Never -- bash

# Check DNS
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup henery-service
```

## Docker Commands

### Build & Push
```bash
# Build image
docker build -t yourusername/henery-hire-tracker:latest .

# Build with specific tag
docker build -t yourusername/henery-hire-tracker:v1.0.0 .

# Build and tag multiple
docker build \
  -t yourusername/henery-hire-tracker:latest \
  -t yourusername/henery-hire-tracker:$(git rev-parse --short HEAD) \
  .

# Login to registry
docker login

# Push image
docker push yourusername/henery-hire-tracker:latest

# Push all tags
docker push yourusername/henery-hire-tracker --all-tags
```

### Local Testing
```bash
# Run container locally
docker run -p 5000:5000 \
  -e ANTHROPIC_API_KEY=your_key \
  -v $(pwd)/data:/app/data \
  yourusername/henery-hire-tracker:latest

# Run with all mounts
docker run -p 5000:5000 \
  -e ANTHROPIC_API_KEY=your_key \
  -v $(pwd)/credentials.json:/app/credentials.json:ro \
  -v $(pwd)/token.json:/app/token.json:ro \
  -v $(pwd)/config.yaml:/app/config.yaml:ro \
  -v $(pwd)/data:/app/data \
  yourusername/henery-hire-tracker:latest

# Shell into running container
docker exec -it <container_id> sh

# View logs
docker logs <container_id>
docker logs -f <container_id>
```

### Image Management
```bash
# List images
docker images | grep henery

# Remove image
docker rmi yourusername/henery-hire-tracker:latest

# Prune unused images
docker image prune -a

# Inspect image
docker inspect yourusername/henery-hire-tracker:latest

# View image history (layers)
docker history yourusername/henery-hire-tracker:latest
```

## CircleCI Commands

### CircleCI CLI (Optional)
```bash
# Install CLI
curl -fLSs https://circle.ci/cli | bash

# Validate config
circleci config validate

# Process config (expand orbs)
circleci config process .circleci/config.yml

# Run job locally
circleci local execute --job test
```

### Common CircleCI Tasks
```bash
# Get your KUBECONFIG base64 encoded
cat ~/.kube/config | base64 -w 0

# Trigger pipeline manually (via API)
curl -X POST \
  https://circleci.com/api/v2/project/github/username/repo/pipeline \
  -H "Circle-Token: YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"branch":"main"}'
```

## Quick Setup Commands

### Complete Deployment
```bash
# 1. Get your IP
MY_IP=$(curl -s ifconfig.me)
echo "Your IP: $MY_IP"

# 2. Update configs
sed -i "s/YOUR_PUBLIC_IP/$MY_IP/g" k8s/ingress.yaml
sed -i "s|YOUR_DOCKER_REGISTRY|docker.io/yourusername|g" k8s/deployment.yaml

# 3. Create secrets
kubectl create secret generic henery-secrets \
  --from-literal=ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY" \
  --from-file=credentials.json=../credentials.json \
  --from-file=token.json=../token.json \
  --from-file=config.yaml=../config.yaml

# 4. Apply manifests
kubectl apply -f k8s/

# 5. Wait for ready
kubectl wait --for=condition=ready pod -l app=henery --timeout=300s

# 6. Get Ingress IP
kubectl get ingress henery-ingress
```

### Complete Teardown
```bash
# Delete everything
kubectl delete -f k8s/

# Delete secrets
kubectl delete secret henery-secrets

# Delete PVC (this deletes your data!)
kubectl delete pvc henery-data

# Verify deletion
kubectl get all -l app=henery
```

## Monitoring Commands

### Watch Resources
```bash
# Watch pods
kubectl get pods -l app=henery -w

# Watch deployment rollout
kubectl rollout status deployment/henery-app -w

# Watch events
kubectl get events -w
```

### Check Health
```bash
# Get pod status
kubectl get pods -l app=henery -o jsonpath='{.items[0].status.phase}'

# Check if deployment is ready
kubectl get deployment henery-app -o jsonpath='{.status.conditions[?(@.type=="Available")].status}'

# Get pod restart count
kubectl get pods -l app=henery -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}'

# Get pod age
kubectl get pods -l app=henery -o jsonpath='{.items[0].metadata.creationTimestamp}'
```

## Testing Commands

### Test Application
```bash
# Get Ingress IP
INGRESS_IP=$(kubectl get ingress henery-ingress -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Test from allowed IP
curl -I http://$INGRESS_IP/

# Test API endpoint
curl http://$INGRESS_IP/api/jobs

# Test health check
curl http://$INGRESS_IP/api/jobs?limit=1

# Test from blocked IP (should get fallback)
curl http://$INGRESS_IP/ --header "X-Forwarded-For: 1.2.3.4"
```

### Test Ingress
```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# Check ingress controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller --tail=50

# Test without Ingress (direct to service)
kubectl port-forward svc/henery-service 8080:80
curl http://localhost:8080/
```

## Emergency Commands

### Pod Crashing
```bash
# Check why pod crashed
kubectl describe pod -l app=henery | grep -A 20 "State:"
kubectl logs -l app=henery --previous

# Force delete stuck pod
kubectl delete pod -l app=henery --force --grace-period=0
```

### Rollback Deployment
```bash
# View history
kubectl rollout history deployment/henery-app

# Rollback to previous
kubectl rollout undo deployment/henery-app

# Rollback to specific revision
kubectl rollout undo deployment/henery-app --to-revision=2
```

### Reset Everything
```bash
# Delete all Henery resources
kubectl delete all -l app=henery
kubectl delete secret henery-secrets
kubectl delete configmap henery-config henery-fallback-html
kubectl delete pvc henery-data
kubectl delete ingress henery-ingress

# Recreate from scratch
./setup.sh
```

## Useful Aliases

Add these to your `~/.bashrc` or `~/.zshrc`:

```bash
# Kubernetes shortcuts
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgd='kubectl get deployments'
alias kgs='kubectl get services'
alias kl='kubectl logs'
alias kx='kubectl exec -it'
alias kdel='kubectl delete'

# Henery specific
alias hen='kubectl get all -l app=henery'
alias henlog='kubectl logs -l app=henery -f'
alias henpod='kubectl get pods -l app=henery'
alias hensh='kubectl exec -it deployment/henery-app -- sh'
```

## One-Liners

```bash
# Get pod name
POD=$(kubectl get pod -l app=henery -o jsonpath='{.items[0].metadata.name}')

# Tail logs of latest pod
kubectl logs $(kubectl get pod -l app=henery -o jsonpath='{.items[0].metadata.name}') -f

# Shell into latest pod
kubectl exec -it $(kubectl get pod -l app=henery -o jsonpath='{.items[0].metadata.name}') -- sh

# Get image version currently deployed
kubectl get deployment henery-app -o jsonpath='{.spec.template.spec.containers[0].image}'

# Count restarts
kubectl get pods -l app=henery -o jsonpath='{.items[*].status.containerStatuses[0].restartCount}'

# Get all pod IPs
kubectl get pods -l app=henery -o jsonpath='{.items[*].status.podIP}'
```
