#!/bin/bash

# 🚀 Complete deployment script with secrets management
# Usage: ./scripts/deploy.sh <environment> <docker-username>

set -e

ENVIRONMENT=${1:-production}
DOCKER_USERNAME=${2}
REGION="us-east-1"
EKS_CLUSTER="my-3-tier-cluster"
NAMESPACE="3-tier-app"
BUILD_NUMBER=${BUILD_NUMBER:-latest}

if [ -z "$DOCKER_USERNAME" ]; then
    echo "❌ Docker username required"
    echo "Usage: ./scripts/deploy.sh <environment> <docker-username>"
    exit 1
fi

echo "=========================================="
echo "🚀 Deploying 3-Tier Application"
echo "=========================================="
echo "Environment: $ENVIRONMENT"
echo "Docker User: $DOCKER_USERNAME"
echo "Build: $BUILD_NUMBER"
echo ""

# 1. Build Docker images
echo "📦 Building Docker images..."
docker build -t "$DOCKER_USERNAME/3-tier-backend:$BUILD_NUMBER" backend/
docker build -t "$DOCKER_USERNAME/3-tier-frontend:$BUILD_NUMBER" frontend/
echo "✅ Docker images built"
echo ""

# 2. Push to registry
echo "📤 Pushing to Docker Hub..."
docker push "$DOCKER_USERNAME/3-tier-backend:$BUILD_NUMBER"
docker push "$DOCKER_USERNAME/3-tier-frontend:$BUILD_NUMBER"
echo "✅ Images pushed"
echo ""

# 3. Configure kubectl
echo "🔗 Configuring kubectl..."
aws eks update-kubeconfig \
    --name "$EKS_CLUSTER" \
    --region "$REGION"
echo "✅ kubectl configured"
echo ""

# 4. Create namespace
echo "📝 Creating namespace..."
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
echo "✅ Namespace ready"
echo ""

# 5. Update Kubernetes manifests with new image tags
echo "🔄 Updating Kubernetes manifests..."
sed -i "s|image: .*3-tier-backend:.*|image: $DOCKER_USERNAME/3-tier-backend:$BUILD_NUMBER|g" \
    kubernetes/backend-deployment.yaml
sed -i "s|image: .*3-tier-frontend:.*|image: $DOCKER_USERNAME/3-tier-frontend:$BUILD_NUMBER|g" \
    kubernetes/frontend-deployment.yaml
echo "✅ Manifests updated"
echo ""

# 6. Apply IRSA configuration
echo "🔐 Applying IRSA configuration..."
kubectl apply -f kubernetes/serviceaccount.yaml
echo "✅ Service accounts configured"
echo ""

# 7. Setup AWS Secrets Manager (if first time)
echo "🔑 Setting up secrets..."
if ! aws secretsmanager describe-secret --secret-id "3-tier-app/database" --region "$REGION" 2>/dev/null; then
    echo "Creating secrets in AWS Secrets Manager..."
    ./scripts/setup-secrets.sh "$REGION" "$ENVIRONMENT"
fi
echo "✅ Secrets configured"
echo ""

# 8. Deploy External Secrets Operator (if not installed)
echo "🔄 Checking External Secrets Operator..."
if ! kubectl get namespace external-secrets-system 2>/dev/null; then
    echo "Installing External Secrets Operator..."
    helm repo add external-secrets https://charts.external-secrets.io
    helm repo update
    helm install external-secrets external-secrets/external-secrets \
        -n external-secrets-system --create-namespace
fi
echo "✅ External Secrets Operator ready"
echo ""

# 9. Deploy External Secret
echo "🔐 Deploying External Secret..."
kubectl apply -f kubernetes/external-secrets-operator.yaml
echo "Waiting for secret sync (up to 30 seconds)..."
sleep 5
for i in {1..6}; do
    if kubectl get secret 3-tier-db-secret -n "$NAMESPACE" 2>/dev/null; then
        echo "✅ Secret synced successfully"
        break
    fi
    echo "  Waiting... ($i/6)"
    sleep 5
done
echo ""

# 10. Deploy database tier
echo "📦 Deploying Database tier..."
kubectl apply -f kubernetes/namespace.yaml
kubectl apply -f kubernetes/database-deployment.yaml
kubectl apply -f kubernetes/database-service.yaml
echo "Waiting for database pod..."
kubectl wait --for=condition=ready pod \
    -l app=database \
    -n "$NAMESPACE" \
    --timeout=120s
echo "✅ Database deployed"
echo ""

# 11. Deploy backend tier
echo "📦 Deploying Backend tier..."
kubectl apply -f kubernetes/backend-deployment.yaml
kubectl apply -f kubernetes/backend-service.yaml
echo "Waiting for backend pods..."
kubectl wait --for=condition=ready pod \
    -l app=backend \
    -n "$NAMESPACE" \
    --timeout=120s
echo "✅ Backend deployed"
echo ""

# 12. Deploy frontend tier
echo "📦 Deploying Frontend tier..."
kubectl apply -f kubernetes/frontend-deployment.yaml
kubectl apply -f kubernetes/frontend-service.yaml
echo "Waiting for frontend pods..."
kubectl wait --for=condition=ready pod \
    -l app=frontend \
    -n "$NAMESPACE" \
    --timeout=120s
echo "✅ Frontend deployed"
echo ""

# 13. Get service information
echo "=========================================="
echo "✅ Deployment Complete!"
echo "=========================================="
echo ""
echo "📋 Service Information:"
kubectl get svc -n "$NAMESPACE"
echo ""

# Get LoadBalancer URL
FRONTEND_URL=$(kubectl get svc frontend-service -n "$NAMESPACE" \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

echo "🌐 Frontend URL: http://$FRONTEND_URL"
echo ""

# 14. Verification
echo "🔍 Verification:"
echo ""
echo "  Pods:"
kubectl get pods -n "$NAMESPACE"
echo ""
echo "  Deployments:"
kubectl get deployments -n "$NAMESPACE"
echo ""

# Check backend health
BACKEND_POD=$(kubectl get pod -l app=backend -n "$NAMESPACE" -o jsonpath='{.items[0].metadata.name}')
echo "  Backend health check..."
kubectl exec "$BACKEND_POD" -n "$NAMESPACE" -- curl -s http://localhost:5050/health | jq '.'
echo ""

echo "✅ All systems operational!"
```

---

## 📋 Part 7: Complete Deployment Steps (Copy-Paste)

### Step 1: Setup Local Development

```bash
# 1. Clone repository
git clone https://github.com/YOUR_USERNAME/3-tier-devops-project.git
cd 3-tier-devops-project

# 2. Create .env file (NEVER commit this!)
cp backend/.env.example backend/.env
# Edit backend/.env with your LOCAL database credentials

# 3. Verify .gitignore
cat .gitignore
# Should contain: .env, .env.*.local, node_modules/

# 4. Test locally with Docker Compose
docker-compose up -d

# 5. Verify services
docker-compose ps
curl http://localhost:5050/health  # Backend health
curl http://localhost:3000         # Frontend
curl http://localhost:5432 -v      # Database (connection test)

# 6. Stop local environment
docker-compose down
```

### Step 2: Setup AWS Secrets Manager

```bash
# 1. Set your AWS account details
export AWS_REGION="us-east-1"
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# 2. Run secrets setup script
chmod +x scripts/setup-secrets.sh
./scripts/setup-secrets.sh "$AWS_REGION" "production"

# 3. Verify secret was created
aws secretsmanager describe-secret \
    --secret-id "3-tier-app/database" \
    --region "$AWS_REGION"

# 4. View secret value (DON'T commit this!)
aws secretsmanager get-secret-value \
    --secret-id "3-tier-app/database" \
    --region "$AWS_REGION" \
    --query 'SecretString' \
    --output text | jq '.'
```

### Step 3: Setup IRSA on EKS

```bash
# 1. Setup IRSA
chmod +x scripts/setup-irsa.sh
./scripts/setup-irsa.sh "$AWS_REGION" "my-3-tier-cluster"

# 2. Verify OIDC provider
aws iam list-open-id-connect-providers

# 3. Get provider details
OIDC_ID=$(aws eks describe-cluster \
    --name "my-3-tier-cluster" \
    --region "$AWS_REGION" \
    --query 'cluster.identity.oidc.issuer' \
    --output text | cut -d '/' -f 5)

echo "OIDC Provider ID: $OIDC_ID"
```

### Step 4: Deploy Application

```bash
# 1. Update service account with correct IAM role ARN
# Edit kubernetes/serviceaccount.yaml and update the role-arn annotation
# with the actual role ARN from setup-secrets.sh output

# 2. Run deployment script
export DOCKER_USERNAME="your_docker_hub_username"
chmod +x scripts/deploy.sh
./scripts/deploy.sh "production" "$DOCKER_USERNAME"

# 3. Watch deployment progress
kubectl get pods -n 3-tier-app -w

# 4. Check service status
kubectl get svc -n 3-tier-app

# 5. Get frontend URL
kubectl get svc frontend-service -n 3-tier-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### Step 5: Verify Secrets are NOT Exposed

```bash
# 1. Check pod environment variables (should NOT have secrets)
BACKEND_POD=$(kubectl get pod -l app=backend -n 3-tier-app -o jsonpath='{.items[0].metadata.name}')
kubectl exec "$BACKEND_POD" -n 3-tier-app -- env | grep DB_
# Should show nothing! Secrets come from AWS Secrets Manager at runtime

# 2. Check Kubernetes secret exists
kubectl get secret 3-tier-db-secret -n 3-tier-app -o yaml
# Only visible in Kubernetes, not in pod environment

# 3. Verify backend can access AWS Secrets Manager
kubectl logs "$BACKEND_POD" -n 3-tier-app
# Should show: "✅ Successfully fetched secrets from AWS Secrets Manager"

# 4. Test API
FRONTEND_URL=$(kubectl get svc frontend-service -n 3-tier-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl http://$FRONTEND_URL/api/users
```

---

## 🧹 Part 8: Cleanup & Security Verification