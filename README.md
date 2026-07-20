# 🚀 K8s LLM App

Full-stack LLM application running on **Kind (Kubernetes in Docker)** cluster.

## Architecture

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Ingress   │────▶│   Frontend  │────▶│   Backend   │
│  (NGINX)    │     │   (React)   │     │  (FastAPI)  │
└─────────────┘     └─────────────┘     └──────┬──────┘
                                               │
                         ┌─────────────────────┼─────────────────────┐
                         │                     │                     │
                         ▼                     ▼                     ▼
                   ┌──────────┐        ┌──────────┐          ┌──────────┐
                   │  MySQL   │        │  Ollama  │          │ ConfigMap│
                   │ (Stateful)│       │  (LLM)   │          │  Secret  │
                   └──────────┘        └──────────┘          └──────────┘
```

## Quick Start

### Prerequisites
- [Docker](https://docs.docker.com/get-docker/)
- [Kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

### 1. Clone & Setup
```bash
git clone https://github.com/YOUR_USERNAME/k8s-llm-app.git
cd k8s-llm-app
```

### 2. Create Kind Cluster with Local Registry
```bash
./scripts/setup-local-registry.sh
kind create cluster --config kind-config.yaml
```

### 3. Build & Push Images to Local Registry
```bash
# Backend
docker build -t localhost:5001/backend:latest ./backend
docker push localhost:5001/backend:latest

# Frontend
docker build -t localhost:5001/frontend:latest ./frontend
docker push localhost:5001/frontend:latest
```

### 4. Deploy Everything
```bash
./deploy.sh
```

### 5. Access the App
```bash
open http://localhost
# or
curl http://localhost/api/health
```

## Project Structure

| Directory | Purpose |
|-----------|---------|
| `k8s/` | All Kubernetes manifests |
| `backend/` | FastAPI Python backend |
| `frontend/` | React frontend |
| `scripts/` | Helper scripts |

## Useful Commands

```bash
# View all resources
kubectl get all -n llm-app

# Check logs
kubectl logs -f deployment/backend -n llm-app
kubectl logs -f deployment/llm -n llm-app

# Port-forward MySQL for local access
kubectl port-forward svc/mysql 3306:3306 -n llm-app

# Restart deployments
kubectl rollout restart deployment/backend -n llm-app

# Delete everything
kubectl delete namespace llm-app
kind delete cluster
```

## Customization

- **Change LLM Model**: Edit `k8s/llm/deployment.yaml` → `OLLAMA_MODEL` env var
- **Change DB Password**: Edit `k8s/secrets.yaml` (base64 encode)
- **Scale Backend**: `kubectl scale deployment backend --replicas=3 -n llm-app`

## License
MIT
