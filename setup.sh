#!/bin/bash
# Henery K8s Deployment - Local Setup Script
# This script helps you deploy Henery to a local Kubernetes cluster (minikube/kind)

set -e  # Exit on error

echo "🐷 Henery the Hire Tracker - Kubernetes Deployment Setup"
echo "=========================================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo "📋 Checking prerequisites..."

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl not found. Please install: https://kubernetes.io/docs/tasks/tools/${NC}"
    exit 1
fi

if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker not found. Please install: https://docs.docker.com/get-docker/${NC}"
    exit 1
fi

echo -e "${GREEN}✅ kubectl found: $(kubectl version --client --short)${NC}"
echo -e "${GREEN}✅ Docker found: $(docker --version)${NC}"

# Check if kubectl can connect to a cluster
if ! kubectl cluster-info &> /dev/null; then
    echo -e "${YELLOW}⚠️  No Kubernetes cluster detected${NC}"
    echo ""
    echo "You need a local Kubernetes cluster. Options:"
    echo "  1. Minikube: https://minikube.sigs.k8s.io/docs/start/"
    echo "  2. Kind: https://kind.sigs.k8s.io/docs/user/quick-start/"
    echo "  3. Docker Desktop (built-in): Enable in Settings > Kubernetes"
    echo ""
    read -p "Do you want to try connecting anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo ""
echo "🔑 Step 1: Collecting Your Information"
echo "======================================="

# Get user's public IP
echo ""
echo "Getting your public IP address..."
PUBLIC_IP=$(curl -s ifconfig.me || curl -s icanhazip.com || echo "")
if [ -z "$PUBLIC_IP" ]; then
    echo -e "${YELLOW}⚠️  Could not automatically detect your IP${NC}"
    read -p "Enter your public IP address: " PUBLIC_IP
else
    echo -e "${GREEN}✅ Detected IP: $PUBLIC_IP${NC}"
    read -p "Is this correct? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        read -p "Enter your public IP address: " PUBLIC_IP
    fi
fi

# Get Docker registry info
echo ""
read -p "Enter your Docker registry (e.g., docker.io/username): " DOCKER_REGISTRY

# Get file paths
echo ""
echo "📁 Step 2: Locating Your Files"
echo "==============================="

# Check for required files
REQUIRED_FILES=("credentials.json" "token.json" "config.yaml")
MISSING_FILES=()

for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "../$file" ]; then
        MISSING_FILES+=("$file")
    fi
done

if [ ${#MISSING_FILES[@]} -gt 0 ]; then
    echo -e "${RED}❌ Missing required files:${NC}"
    for file in "${MISSING_FILES[@]}"; do
        echo "   - $file"
    done
    echo ""
    echo "Please ensure these files exist in your Henery project root directory."
    exit 1
fi

echo -e "${GREEN}✅ All required files found${NC}"

echo ""
echo "🔨 Step 3: Creating Kubernetes Resources"
echo "========================================="

# Update ingress with user's IP
echo "Updating Ingress with your IP: $PUBLIC_IP"
sed -i.bak "s/YOUR_PUBLIC_IP/$PUBLIC_IP/g" k8s/ingress.yaml
echo -e "${GREEN}✅ Ingress updated${NC}"

# Update deployment with Docker registry
echo "Updating Deployment with Docker registry: $DOCKER_REGISTRY"
sed -i.bak "s|YOUR_DOCKER_REGISTRY|$DOCKER_REGISTRY|g" k8s/deployment.yaml
echo -e "${GREEN}✅ Deployment updated${NC}"

# Create namespace (if needed)
kubectl create namespace default --dry-run=client -o yaml | kubectl apply -f -

# Create secrets from files
echo ""
echo "Creating Kubernetes secrets..."
kubectl create secret generic henery-secrets \
    --from-literal=ANTHROPIC_API_KEY="${ANTHROPIC_API_KEY:-placeholder}" \
    --from-file=credentials.json=../credentials.json \
    --from-file=token.json=../token.json \
    --from-file=config.yaml=../config.yaml \
    --dry-run=client -o yaml | kubectl apply -f -

echo -e "${GREEN}✅ Secrets created${NC}"

# Apply Kubernetes manifests
echo ""
echo "Applying Kubernetes manifests..."

kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/fallback-configmap.yaml
kubectl apply -f k8s/pvc.yaml
kubectl apply -f k8s/fallback-deployment.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml

echo -e "${GREEN}✅ All manifests applied${NC}"

echo ""
echo "⏳ Step 4: Waiting for Deployment"
echo "=================================="

echo "Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=henery --timeout=300s

echo ""
echo -e "${GREEN}✅ Deployment complete!${NC}"

echo ""
echo "📊 Deployment Status"
echo "===================="
kubectl get deployment henery-app -n default
echo ""
kubectl get pods -l app=henery -n default
echo ""
kubectl get svc henery-service -n default
echo ""
kubectl get ingress henery-ingress -n default

echo ""
echo "🎉 Success! Henery is now running on Kubernetes!"
echo ""
echo "📝 Next steps:"
echo "   1. Get the Ingress IP: kubectl get ingress henery-ingress"
echo "   2. Add to /etc/hosts if using local cluster"
echo "   3. Access your application at the Ingress address"
echo ""
echo "🔍 Useful commands:"
echo "   View logs:   kubectl logs -l app=henery -f"
echo "   Shell into pod: kubectl exec -it deployment/henery-app -- sh"
echo "   Check status: kubectl get all -l app=henery"
echo ""
