#!/bin/bash
set -e

echo "🚀 K8s LLM App - One-Shot Deploy"
echo "================================="

# Check prerequisites
command -v kind >/dev/null 2>&1 || { echo "❌ kind is required but not installed. Aborting." >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "❌ kubectl is required but not installed. Aborting." >&2; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "❌ docker is required but not installed. Aborting." >&2; exit 1; }

# Create cluster if not exists
if ! kind get clusters | grep -q "kind"; then
    echo "📦 Creating Kind cluster..."
    kind create cluster --config kind-config.yaml
else
    echo "✅ Kind cluster already exists"
fi

# Setup local registry
echo "🔧 Setting up local registry..."
./scripts/setup-local-registry.sh

# Install NGINX Ingress
echo "🌐 Installing NGINX Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

echo "⏳ Waiting for Ingress controller..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=180s

# Build and push images
echo "🏗️  Building backend image..."
docker build -t localhost:5001/backend:latest ./backend
docker push localhost:5001/backend:latest

echo "🏗️  Building frontend image..."
docker build -t localhost:5001/frontend:latest ./frontend
docker push localhost:5001/frontend:latest

# Deploy K8s resources
echo "📋 Deploying Kubernetes resources..."
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/secrets.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/mysql/
kubectl apply -f k8s/llm/
kubectl apply -f k8s/backend/
kubectl apply -f k8s/frontend/
kubectl apply -f k8s/ingress.yaml

# Create ConfigMap for MySQL init scripts
kubectl create configmap mysql-init-scripts \
  --from-file=k8s/mysql/init.sql \
  -n llm-app \
  --dry-run=client -o yaml | kubectl apply -f -

# Wait for deployments
echo "⏳ Waiting for deployments to be ready..."

echo "  - MySQL..."
kubectl rollout status deployment/mysql -n llm-app --timeout=180s

echo "  - LLM (Ollama) - This may take a while as it downloads the model..."
kubectl rollout status deployment/llm -n llm-app --timeout=600s

echo "  - Backend..."
kubectl rollout status deployment/backend -n llm-app --timeout=180s

echo "  - Frontend..."
kubectl rollout status deployment/frontend -n llm-app --timeout=180s

echo ""
echo "✅ Deployment Complete!"
echo "======================"
echo "🌐 Access your app at: http://localhost"
echo ""
echo "📊 Useful commands:"
echo "  kubectl get all -n llm-app"
echo "  kubectl logs -f deployment/llm -n llm-app"
echo "  kubectl logs -f deployment/backend -n llm-app"
echo ""
echo "🗑️  To clean up:"
echo "  kind delete cluster"
