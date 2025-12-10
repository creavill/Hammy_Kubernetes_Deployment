# 🏗️ Henery Kubernetes Architecture

## High-Level Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                          Internet                                    │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                ┌────────────┴───────────┐
                │   Your IP: ✅          │
                │   Other IPs: ❌        │
                └────────────┬───────────┘
                             │
┌────────────────────────────▼────────────────────────────────────────┐
│                    Kubernetes Cluster                                │
│                                                                      │
│  ┌────────────────────────────────────────────────────────────┐   │
│  │              Nginx Ingress Controller                       │   │
│  │  (IP Whitelisting + Custom Error Pages)                    │   │
│  └──────────┬─────────────────────────────────┬───────────────┘   │
│             │                                  │                    │
│    ┌────────▼──────────┐          ┌──────────▼──────────┐         │
│    │  henery-service   │          │ fallback-service    │         │
│    │  (ClusterIP)      │          │ (ClusterIP)         │         │
│    └────────┬──────────┘          └──────────┬──────────┘         │
│             │                                  │                    │
│    ┌────────▼──────────┐          ┌──────────▼──────────┐         │
│    │  henery-app pod   │          │ henery-fallback     │         │
│    │                   │          │ pod (nginx)         │         │
│    │  ┌──────────────┐ │          │                     │         │
│    │  │ Flask App    │ │          │  ┌────────────────┐ │         │
│    │  │ :5000        │ │          │  │  403.html      │ │         │
│    │  └──────────────┘ │          │  │  (Static Page) │ │         │
│    │                   │          │  └────────────────┘ │         │
│    │  Volumes:         │          └─────────────────────┘         │
│    │  • data (PVC)     │                                           │
│    │  • secrets        │                                           │
│    │  • config         │                                           │
│    └───────────────────┘                                           │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │                   Persistent Storage                         │  │
│  │  ┌──────────────────────────────────────────────────────┐  │  │
│  │  │  henery-data PVC (1Gi)                               │  │  │
│  │  │  • jobs.db (SQLite database)                         │  │  │
│  │  └──────────────────────────────────────────────────────┘  │  │
│  └─────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │                 Configuration & Secrets                      │  │
│  │  ┌──────────────────┐  ┌─────────────────────────────────┐ │  │
│  │  │  ConfigMap       │  │  Secret (henery-secrets)        │ │  │
│  │  │  • FLASK_ENV     │  │  • ANTHROPIC_API_KEY            │ │  │
│  │  │  • DATABASE_PATH │  │  • credentials.json (Gmail)     │ │  │
│  │  └──────────────────┘  │  • token.json (Gmail)           │ │  │
│  │                        │  • config.yaml (personal info)  │ │  │
│  │                        └─────────────────────────────────┘ │  │
│  └─────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Request Flow

### Authorized IP (Your IP):
```
1. Browser Request (Your IP)
   ↓
2. Nginx Ingress (IP Check: ✅ PASS)
   ↓
3. henery-service (ClusterIP)
   ↓
4. henery-app pod (Flask :5000)
   ↓
5. Response: Application loads ✅
```

### Unauthorized IP (Other IPs):
```
1. Browser Request (Other IP)
   ↓
2. Nginx Ingress (IP Check: ❌ FAIL)
   ↓
3. fallback-service (ClusterIP)
   ↓
4. henery-fallback pod (nginx serving 403.html)
   ↓
5. Response: Static page "Access Restricted" ⚠️
```

## CircleCI Pipeline Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                      GitHub Repository                          │
│                                                                 │
│  Commit to main branch triggers webhook ──────────────────┐    │
└──────────────────────────────────────────────────────────│────┘
                                                            │
                                                            ▼
┌────────────────────────────────────────────────────────────────┐
│                        CircleCI                                │
│                                                                │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │  Job 1: Test                                             │ │
│  │  • Install dependencies                                  │ │
│  │  • Syntax validation                                     │ │
│  │  • File existence checks                                 │ │
│  └─────────────────────┬────────────────────────────────────┘ │
│                        │ ✅ Pass                                │
│                        ▼                                        │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │  Job 2: Build & Push                                     │ │
│  │  • Build Docker image                                    │ │
│  │  • Tag: latest, git-sha, branch                          │ │
│  │  • Push to Docker Hub                                    │ │
│  └─────────────────────┬────────────────────────────────────┘ │
│                        │ ✅ Pass                                │
│                        ▼                                        │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │  Job 3: Deploy to Kubernetes                             │ │
│  │  • Configure kubectl                                     │ │
│  │  • Update deployment image                               │ │
│  │  • Wait for rollout                                      │ │
│  │  • Verify deployment                                     │ │
│  └─────────────────────┬────────────────────────────────────┘ │
│                        │ ✅ Success                             │
└────────────────────────┼────────────────────────────────────────┘
                         │
                         ▼
┌────────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                          │
│                                                                │
│  Rolling update triggered:                                     │
│  • Old pod continues serving traffic                           │
│  • New pod starts (with new image)                             │
│  • Health checks pass                                          │
│  • Traffic switches to new pod                                 │
│  • Old pod terminates                                          │
│  • Zero downtime! ✅                                           │
└────────────────────────────────────────────────────────────────┘
```

## Security Layers

```
┌─────────────────────────────────────────────────────────────────┐
│  Layer 1: Network Security                                      │
│  • IP Whitelisting at Ingress                                   │
│  • Only YOUR_IP/32 allowed                                      │
└─────────────────┬───────────────────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────────────────┐
│  Layer 2: Kubernetes RBAC (Optional)                            │
│  • Service accounts                                             │
│  • Role-based permissions                                       │
└─────────────────┬───────────────────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────────────────┐
│  Layer 3: Secret Management                                     │
│  • Kubernetes Secrets (base64 encoded)                          │
│  • Encrypted at rest (if cluster configured)                    │
│  • Read-only mounts                                             │
└─────────────────┬───────────────────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────────────────┐
│  Layer 4: Container Security                                    │
│  • Non-root user (UID 1000)                                     │
│  • Read-only root filesystem (optional)                         │
│  • Resource limits (CPU/Memory)                                 │
└─────────────────┬───────────────────────────────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────────────────────────────┐
│  Layer 5: Application Security                                  │
│  • No secrets in code                                           │
│  • Environment variable injection                               │
│  • Secure Gmail OAuth (read-only scope)                         │
└─────────────────────────────────────────────────────────────────┘
```

## Kubernetes Resources Breakdown

```
Namespace: default
│
├── Deployments
│   ├── henery-app (1 replica)
│   │   └── Pod: henery-app-xxxxxxxxx-xxxxx
│   │       ├── Container: henery-app (Flask)
│   │       ├── Image: yourusername/henery-hire-tracker:latest
│   │       ├── Port: 5000
│   │       ├── Env: ANTHROPIC_API_KEY (from Secret)
│   │       ├── Volumes:
│   │       │   ├── data (PVC) → /app/data
│   │       │   ├── credentials.json (Secret) → /app/credentials.json
│   │       │   ├── token.json (Secret) → /app/token.json
│   │       │   └── config.yaml (Secret) → /app/config.yaml
│   │       ├── Resources:
│   │       │   ├── Requests: 256Mi RAM, 250m CPU
│   │       │   └── Limits: 512Mi RAM, 500m CPU
│   │       └── Probes:
│   │           ├── Liveness: /api/jobs (restart if fails)
│   │           └── Readiness: /api/jobs (don't send traffic if fails)
│   │
│   └── henery-fallback (1 replica)
│       └── Pod: henery-fallback-xxxxxxxxx-xxxxx
│           ├── Container: nginx (Alpine)
│           ├── Port: 80
│           └── Volume: fallback-html (ConfigMap) → /usr/share/nginx/html
│
├── Services
│   ├── henery-service (ClusterIP)
│   │   ├── Port: 80 → 5000
│   │   ├── Selector: app=henery, component=backend
│   │   └── Session Affinity: ClientIP
│   │
│   └── henery-fallback-service (ClusterIP)
│       ├── Port: 80 → 80
│       └── Selector: app=henery, component=fallback
│
├── Ingress
│   └── henery-ingress
│       ├── Class: nginx
│       ├── Host: henery.yourdomain.com
│       ├── Annotations:
│       │   ├── whitelist-source-range: YOUR_IP/32
│       │   ├── enable-cors: true
│       │   ├── custom-http-errors: 403
│       │   └── default-backend: henery-fallback-service
│       └── Rules:
│           ├── / → henery-service:80
│           └── /api → henery-service:80
│
├── PersistentVolumeClaim
│   └── henery-data
│       ├── Access Mode: ReadWriteOnce
│       ├── Storage: 1Gi
│       └── Used by: henery-app pod (/app/data)
│
├── ConfigMaps
│   ├── henery-config
│   │   └── Data: FLASK_ENV, DATABASE_PATH, etc.
│   │
│   └── henery-fallback-html
│       └── Data: 403.html (static page)
│
└── Secrets
    └── henery-secrets
        └── Data (base64 encoded):
            ├── ANTHROPIC_API_KEY
            ├── credentials.json
            ├── token.json
            └── config.yaml
```

## Data Flow: Gmail Scan to Database

```
1. Scheduled Job / Manual Trigger
   ↓
2. Flask App reads credentials
   ├── /app/credentials.json (mounted from Secret)
   └── /app/token.json (mounted from Secret)
   ↓
3. Gmail API Call (OAuth)
   ├── Read emails
   └── Parse job alerts
   ↓
4. Claude AI Analysis (Anthropic API)
   ├── API Key from Environment (Secret)
   └── Resume from config.yaml (Secret)
   ↓
5. Save to SQLite Database
   └── /app/data/jobs.db (PVC)
   ↓
6. User accesses dashboard
   ├── Browser → Ingress (IP check)
   └── View jobs from database
```

## Deployment Strategies

### Current: Rolling Update (Default)
```
Time: 0s    Old Pod ████████████ (serving traffic)
         
Time: 30s   Old Pod ████████████ (serving traffic)
            New Pod ░░░░░░░░░░░░ (starting)

Time: 60s   Old Pod ████████████ (serving traffic)
            New Pod ████████████ (healthy, ready)

Time: 90s   Old Pod ░░░░░░░░░░░░ (draining)
            New Pod ████████████ (serving traffic)

Time: 120s  New Pod ████████████ (serving traffic)

Zero downtime! ✅
```

### Alternative: Recreate (Not Used)
```
Time: 0s    Old Pod ████████████ (serving traffic)
         
Time: 30s   [No pods running] ❌ Downtime!

Time: 60s   New Pod ████████████ (serving traffic)

Not ideal for production!
```

## Cost Breakdown (Estimated)

### Local Development
```
Cost: $0/month
Resources: Your laptop/desktop
```

### Cloud Deployment (e.g., GKE/EKS)
```
Kubernetes Cluster:
├── 2 nodes × e2-small     = $25/month
├── Load Balancer          = $15/month
├── Persistent Disk (1Gi)  = $0.04/month
└── Egress traffic         = ~$5/month
                              ──────────
Total:                        ~$45/month

Could reduce to ~$20/month with:
- 1 node preemptible instance
- No load balancer (NodePort)
```

---

## Key Takeaways for Interview

1. **Multi-layer security**: IP whitelisting, secrets, non-root containers
2. **High availability**: Health checks, rolling updates, persistent storage
3. **CI/CD automation**: Test → Build → Deploy fully automated
4. **Production-ready**: Monitoring hooks, resource limits, graceful degradation
5. **Cost-effective**: Can run on $5/month single node for demo

```
