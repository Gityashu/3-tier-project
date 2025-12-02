#!/bin/bash

# 🔐 Setup IRSA (IAM Roles for Service Accounts) for EKS
# This allows Kubernetes pods to assume IAM roles

set -e

REGION=${1:-us-east-1}
EKS_CLUSTER_NAME=${2:-my-3-tier-cluster}
NAMESPACE="3-tier-app"

echo "=========================================="
echo "👤 Setting up IRSA"
echo "=========================================="
echo "Cluster: $EKS_CLUSTER_NAME"
echo "Region: $REGION"
echo "Namespace: $NAMESPACE"
echo ""

# 1. Get cluster OIDC issuer
echo "🔍 Getting EKS OIDC issuer..."
OIDC_ISSUER=$(aws eks describe-cluster \
    --name "$EKS_CLUSTER_NAME" \
    --region "$REGION" \
    --query 'cluster.identity.oidc.issuer' \
    --output text)

echo "✅ OIDC Issuer: $OIDC_ISSUER"
echo ""

# 2. Extract OIDC provider ID
OIDC_ID=$(echo "$OIDC_ISSUER" | cut -d '/' -f 5)
echo "✅ OIDC Provider ID: $OIDC_ID"
echo ""

# 3. Create OIDC provider in IAM (if not exists)
echo "📌 Creating OIDC provider in IAM..."
OIDC_PROVIDER_ARN="arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):oidc-provider/oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID"

# Check if provider exists
if aws iam list-open-id-connect-providers | grep -q "$OIDC_ID"; then
    echo "⚠️  OIDC provider already exists"
else
    echo "✅ Creating OIDC provider..."
    aws iam create-open-id-connect-provider \
        --url "https://oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID" \
        --client-id-list sts.amazonaws.com \
        --thumbprint-list $(openssl s_client -showcerts \
            -connect "oidc.eks.$REGION.amazonaws.com:443" \
            </dev/null 2>/dev/null | openssl x509 -fingerprint -noout | \
            sed 's/://g' | awk '{print $NF}')
fi

echo "✅ OIDC Provider ARN: $OIDC_PROVIDER_ARN"
echo ""

# 4. Create namespace (if not exists)
echo "📝 Creating Kubernetes namespace..."
kubectl get namespace "$NAMESPACE" || \
    kubectl create namespace "$NAMESPACE"

echo "✅ Namespace ready: $NAMESPACE"
echo ""

# 5. Output summary
echo "=========================================="
echo "✅ IRSA Setup Complete!"
echo "=========================================="
echo ""
echo "📋 OIDC Configuration:"
echo "  Provider: oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID"
echo "  Provider ARN: $OIDC_PROVIDER_ARN"
echo ""
echo "📝 Use this ARN in IAM roles:"
echo "  Federated: arn:aws:iam::ACCOUNT_ID:oidc-provider/oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID"
echo ""