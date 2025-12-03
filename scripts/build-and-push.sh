#!/bin/bash

set -e

# ===== CONFIGURATION =====
AWS_REGION="us-east-1"
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
BACKEND_REPO="3tier-backend"
FRONTEND_REPO="3tier-frontend"

# Git info for tagging
GIT_COMMIT=$(git rev-parse --short HEAD)
GIT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
BUILD_TAG="${GIT_BRANCH}-${GIT_COMMIT}"
LATEST_TAG="latest"

echo "=========================================="
echo "🚀 Building & Pushing to ECR"
echo "=========================================="
echo "AWS Account: $AWS_ACCOUNT_ID"
echo "AWS Region: $AWS_REGION"
echo "ECR Registry: $ECR_REGISTRY"
echo "Build Tag: $BUILD_TAG"
echo "=========================================="

# ===== LOGIN TO ECR =====
echo ""
echo "🔐 Logging in to ECR..."
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $ECR_REGISTRY

# ===== BUILD BACKEND =====
echo ""
echo "📦 Building backend image..."
docker build \
  -t ${ECR_REGISTRY}/${BACKEND_REPO}:${BUILD_TAG} \
  -t ${ECR_REGISTRY}/${BACKEND_REPO}:${LATEST_TAG} \
  --build-arg NODE_ENV=production \
  --progress=plain \
  -f backend/Dockerfile \
  ./backend

echo "📤 Pushing backend to ECR..."
docker push ${ECR_REGISTRY}/${BACKEND_REPO}:${BUILD_TAG}
docker push ${ECR_REGISTRY}/${BACKEND_REPO}:${LATEST_TAG}

echo "✅ Backend pushed:"
echo "   - ${ECR_REGISTRY}/${BACKEND_REPO}:${BUILD_TAG}"
echo "   - ${ECR_REGISTRY}/${BACKEND_REPO}:${LATEST_TAG}"

# ===== BUILD FRONTEND =====
echo ""
echo "📦 Building frontend image..."
docker build \
  -t ${ECR_REGISTRY}/${FRONTEND_REPO}:${BUILD_TAG} \
  -t ${ECR_REGISTRY}/${FRONTEND_REPO}:${LATEST_TAG} \
  --build-arg REACT_APP_API_URL=https://api.yourdomain.com \
  --build-arg NODE_ENV=production \
  --progress=plain \
  -f frontend/Dockerfile \
  ./frontend

echo "📤 Pushing frontend to ECR..."
docker push ${ECR_REGISTRY}/${FRONTEND_REPO}:${BUILD_TAG}
docker push ${ECR_REGISTRY}/${FRONTEND_REPO}:${LATEST_TAG}

echo "✅ Frontend pushed:"
echo "   - ${ECR_REGISTRY}/${FRONTEND_REPO}:${BUILD_TAG}"
echo "   - ${ECR_REGISTRY}/${FRONTEND_REPO}:${LATEST_TAG}"

# ===== UPDATE DEPLOYMENT MANIFESTS =====
echo ""
echo "📝 Updating Kubernetes manifests..."

# Update backend image in deployment
sed -i.bak \
  "s|image:.*${BACKEND_REPO}.*|image: ${ECR_REGISTRY}/${BACKEND_REPO}:${BUILD_TAG}|g" \
  kubernetes/deployment.yaml

# Update frontend image in deployment
sed -i.bak \
  "s|image:.*${FRONTEND_REPO}.*|image: ${ECR_REGISTRY}/${FRONTEND_REPO}:${BUILD_TAG}|g" \
  kubernetes/deployment-frontend.yaml

rm -f kubernetes/*.bak  # Clean up backup files

echo "✅ Manifests updated"

# ===== SUMMARY =====
echo ""
echo "=========================================="
echo "✅ BUILD & PUSH COMPLETE"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Review manifest changes:"
echo "   git diff kubernetes/"
echo ""
echo "2. Deploy to EKS:"
echo "   kubectl apply -f kubernetes/secretproviderclass.yaml -n 3-tier-app"
echo "   kubectl apply -f kubernetes/deployment.yaml -n 3-tier-app"
echo ""
echo "3. Verify deployment:"
echo "   kubectl get pods -n 3-tier-app"
echo "   kubectl logs -n 3-tier-app -l app=backend -f"
echo ""
echo "=========================================="
