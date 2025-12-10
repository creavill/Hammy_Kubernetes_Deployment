# 🎤 Interview Preparation Checklist

## Pre-Interview Setup (Complete These)

### ☐ 1. Local Testing
- [ ] Docker installed and running
- [ ] Kubernetes cluster running (minikube/kind/Docker Desktop)
- [ ] kubectl configured and connected
- [ ] Public IP obtained: `curl ifconfig.me`
- [ ] Docker image built locally: `docker build -t henery:test .`
- [ ] Test run locally: `docker run -p 5000:5000 henery:test`

### ☐ 2. Secrets Prepared
- [ ] credentials.json (Gmail OAuth)
- [ ] token.json (Gmail token)  
- [ ] config.yaml (personal config)
- [ ] ANTHROPIC_API_KEY (in environment)
- [ ] All secrets created in K8s: `kubectl get secret henery-secrets`

### ☐ 3. Kubernetes Deployed
- [ ] All manifests updated with correct values (IP, registry)
- [ ] ConfigMaps applied: `kubectl get configmap`
- [ ] Secrets created: `kubectl get secret henery-secrets`
- [ ] PVC created: `kubectl get pvc henery-data`
- [ ] Deployments running: `kubectl get deployment henery-app`
- [ ] Services created: `kubectl get svc henery-service`
- [ ] Ingress configured: `kubectl get ingress henery-ingress`
- [ ] Pods healthy: `kubectl get pods -l app=henery`

### ☐ 4. CircleCI Configured
- [ ] Repository connected to CircleCI
- [ ] Environment variables set (DOCKER_USERNAME, DOCKER_PASSWORD, etc.)
- [ ] KUBE_CONFIG base64 encoded and added
- [ ] Test pipeline run: Commit pushed to trigger build
- [ ] Build successful: Check CircleCI dashboard
- [ ] Deployment successful: Pods updated with new image

### ☐ 5. Access Verified
- [ ] Can access from your IP
- [ ] Application loads correctly
- [ ] API endpoints working: `curl http://your-ingress/api/jobs`
- [ ] Fallback page shows for other IPs (test with VPN/mobile)

## Demo Flow for Interview

### 1. Introduction (2 minutes)
```
"I deployed my Henery Hire Tracker using Kubernetes and CircleCI.
Let me walk you through the architecture and deployment pipeline."
```

**Show:**
- Architecture diagram (on paper or whiteboard)
- Project structure in IDE

### 2. Docker (3 minutes)

**Explain:**
- Multi-stage build (if implemented)
- .dockerignore to reduce image size
- Health checks
- Environment variable injection

**Show:**
```bash
# Show Dockerfile
cat Dockerfile

# Show image
docker images | grep henery

# Run locally (optional)
docker run -p 5000:5000 henery:latest
```

### 3. Kubernetes Manifests (5 minutes)

**Walk through each file:**

**ConfigMap:**
```bash
kubectl get configmap henery-config -o yaml
```
- Explain: Non-sensitive configuration
- Point out: Environment variables

**Secrets:**
```bash
kubectl get secret henery-secrets
# Don't show values in interview!
```
- Explain: Sensitive data storage
- Point out: Base64 encoding, mounted as files

**PVC:**
```bash
kubectl get pvc henery-data
```
- Explain: Persistent storage for SQLite
- Discuss: Why single replica (SQLite limitation)

**Deployment:**
```bash
kubectl get deployment henery-app -o yaml
```
- Explain: Rolling updates, replicas
- Point out: Health checks (liveness/readiness)
- Point out: Resource limits
- Point out: Volume mounts for secrets
- Point out: Security context (non-root)

**Service:**
```bash
kubectl get svc henery-service
```
- Explain: ClusterIP, port mapping
- Point out: Session affinity (ClientIP)

**Ingress:**
```bash
kubectl get ingress henery-ingress
```
- Explain: IP whitelisting for security
- Explain: Custom error pages
- Show: nginx annotations

**Fallback Page:**
```bash
kubectl get deployment henery-fallback
```
- Explain: Static page for denied access
- Show: ConfigMap with HTML

### 4. Security (3 minutes)

**Discuss:**
- ✅ IP whitelisting (network layer)
- ✅ Kubernetes Secrets (encrypted at rest if enabled)
- ✅ Read-only secret mounts
- ✅ Non-root container (security context)
- ✅ No secrets in git (.gitignore)
- ✅ Resource limits (prevent resource exhaustion)

**Show:**
```bash
# Demonstrate IP whitelisting
curl http://your-ingress  # From your IP - works
# From other IP - gets fallback page

# Show secret not in git
cat .gitignore | grep -E "(credentials|token|config.yaml)"
```

### 5. CircleCI Pipeline (5 minutes)

**Show CircleCI config:**
```bash
cat .circleci/config.yml
```

**Explain workflow:**
1. **Test job**: Syntax validation, file checks
2. **Build job**: Docker build with multiple tags
3. **Deploy job**: kubectl commands, rollout verification

**Point out:**
- Orbs (reusable config)
- Contexts (shared secrets)
- Filters (branch-specific jobs)
- Caching (faster builds)
- Rollout verification (wait for healthy)

**Show live pipeline:**
- Open CircleCI dashboard
- Show recent successful build
- Click through each job
- Show logs

**Demonstrate deployment:**
```bash
# Show current image
kubectl describe deployment henery-app | grep Image

# Make a small change and commit
git add .
git commit -m "Demo deployment"
git push origin main

# Watch CircleCI build
# Watch Kubernetes rollout
kubectl rollout status deployment/henery-app -w
```

### 6. Live Demo (3 minutes)

**Access the application:**
```bash
# Get Ingress URL
kubectl get ingress henery-ingress

# Open in browser
open http://your-ingress-url
```

**Show:**
- Working application
- API calls working
- Database persisting (show job data)

**Show from different IP:**
- Use VPN or mobile hotspot
- Show fallback page

### 7. Monitoring & Troubleshooting (2 minutes)

**Show commands:**
```bash
# Check pod health
kubectl get pods -l app=henery

# View logs
kubectl logs -l app=henery --tail=50

# Describe pod (show events, mounts, etc.)
kubectl describe pod -l app=henery

# Check resource usage
kubectl top pod -l app=henery

# Show PVC usage
kubectl get pvc henery-data
```

### 8. Q&A Preparation (Common Questions)

**Q: Why single replica for deployment?**
A: "SQLite doesn't support concurrent writes from multiple processes. 
For production, I'd migrate to PostgreSQL and use horizontal scaling with 
multiple replicas and an HPA."

**Q: How do you handle secrets in production?**
A: "Currently using Kubernetes Secrets. For production, I'd use:
- AWS Secrets Manager or HashiCorp Vault
- External Secrets Operator to sync
- Rotate secrets regularly
- Use IRSA/Workload Identity for cloud credentials"

**Q: What about HTTPS?**
A: "I'd add cert-manager with Let's Encrypt for automatic SSL certificates.
Update Ingress with TLS configuration pointing to the cert-manager secret."

**Q: How do you handle database backups?**
A: "For SQLite: CronJob that runs sqlite3 .backup
For production PostgreSQL: Automated snapshots, WAL archiving, point-in-time recovery"

**Q: What monitoring would you add?**
A: "Prometheus for metrics, Grafana for visualization, Loki for logs.
Add ServiceMonitor for Prometheus scraping, instrument app with metrics."

**Q: How do you handle zero-downtime deployments?**
A: "Kubernetes rolling updates with proper health checks.
Set maxUnavailable: 0, minReadySeconds, use readiness probes.
Blue-green or canary deployments for critical changes."

**Q: What about scaling?**
A: "After moving to PostgreSQL:
- HPA for horizontal scaling based on CPU/memory
- VPA for vertical scaling recommendations
- Cluster autoscaling for node capacity"

**Q: CI/CD improvements?**
A: "Add:
- Integration tests before deployment
- Image scanning (Trivy/Snyk)
- Helm for better config management
- GitOps with ArgoCD/Flux
- Preview environments per PR"

## Technical Deep Dives (Be Ready to Explain)

### Kubernetes Concepts
- [ ] Pod lifecycle and restart policies
- [ ] Service discovery (DNS, environment variables)
- [ ] Ingress controller architecture (nginx)
- [ ] Volume types (emptyDir, PVC, ConfigMap, Secret)
- [ ] Resource requests vs limits
- [ ] Namespaces and RBAC
- [ ] Labels and selectors

### Docker Concepts
- [ ] Image layers and caching
- [ ] Multi-stage builds
- [ ] .dockerignore
- [ ] Health checks (CMD vs ENTRYPOINT)
- [ ] Volume mounts
- [ ] Networking (bridge, host, overlay)

### CircleCI Concepts
- [ ] Orbs vs custom commands
- [ ] Workflows vs jobs
- [ ] Contexts for secrets
- [ ] Caching strategies
- [ ] Remote Docker vs machine executor
- [ ] Filters and triggers

### Security Concepts
- [ ] Network policies
- [ ] Pod security policies/standards
- [ ] Secret encryption at rest
- [ ] RBAC (Role-Based Access Control)
- [ ] Service accounts
- [ ] Image vulnerability scanning

## Backup Demo Script

If live demo fails, have screenshots/recordings of:
- [ ] CircleCI pipeline running
- [ ] Kubernetes dashboard showing resources
- [ ] Application working
- [ ] Fallback page for blocked IPs
- [ ] kubectl commands output

## Post-Interview
- [ ] Send thank you email with GitHub repo link
- [ ] Include architecture diagram
- [ ] Highlight specific technologies they mentioned
- [ ] Offer to do a more detailed walkthrough if interested

---

## 🎯 Final Checklist

Before the interview:
- [ ] Everything deployed and working
- [ ] Can access application from your IP
- [ ] Fallback page working for other IPs
- [ ] CircleCI pipeline has at least one successful run
- [ ] All kubectl commands tested and working
- [ ] Practiced demo flow (15-20 minutes total)
- [ ] GitHub repo clean and documented
- [ ] README.md complete with setup instructions

Good luck! 🚀
