#!/bin/bash

# 🔐 Setup AWS Secrets Manager for 3-tier application
# Usage: ./scripts/setup-secrets.sh <region> <environment>

set -e

REGION=${1:-us-east-1}
ENVIRONMENT=${2:-production}
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
SECRET_NAME="3-tier-app/database"

echo "=========================================="
echo "🔐 Setting up AWS Secrets Manager"
echo "=========================================="
echo "Region: $REGION"
echo "Environment: $ENVIRONMENT"
echo "AWS Account ID: $AWS_ACCOUNT_ID"
echo ""

# 1. Create secret in AWS Secrets Manager
echo "📝 Creating secret in AWS Secrets Manager..."

SECRET_VALUE=$(cat <<EOF
{
  "db_host": "postgres-rds.c1234567890.us-east-1.rds.amazonaws.com",
  "db_port": 5432,
  "db_user": "postgres",
  "db_password": "$(openssl rand -base64 32)",
  "db_name": "users_db"
}
EOF
)

# Check if secret already exists
if aws secretsmanager describe-secret --secret-id "$SECRET_NAME" --region "$REGION" 2>/dev/null; then
    echo "⚠️  Secret already exists. Updating..."
    aws secretsmanager update-secret \
        --secret-id "$SECRET_NAME" \
        --secret-string "$SECRET_VALUE" \
        --region "$REGION"
else
    echo "✅ Creating new secret..."
    aws secretsmanager create-secret \
        --name "$SECRET_NAME" \
        --secret-string "$SECRET_VALUE" \
        --region "$REGION" \
        --tags Key=Environment,Value=$ENVIRONMENT Key=Application,Value=3-tier-app
fi

echo "✅ Secret created/updated successfully"
echo ""

# 2. Get secret ARN
SECRET_ARN=$(aws secretsmanager describe-secret \
    --secret-id "$SECRET_NAME" \
    --region "$REGION" \
    --query 'ARN' \
    --output text)

echo "📌 Secret ARN: $SECRET_ARN"
echo ""

# 3. Create IAM policy for backend
echo "🔑 Creating IAM policy..."

POLICY_NAME="3-tier-app-backend-policy"
POLICY_DOCUMENT=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret"
      ],
      "Resource": "$SECRET_ARN"
    }
  ]
}
EOF
)

# Check if policy exists
if aws iam get-policy --policy-name "$POLICY_NAME" 2>/dev/null; then
    echo "⚠️  Policy already exists."
else
    echo "✅ Creating IAM policy..."
    aws iam create-policy \
        --policy-name "$POLICY_NAME" \
        --policy-document "$POLICY_DOCUMENT"
fi

echo ""

# 4. Create IAM role for IRSA
echo "👤 Setting up IRSA (IAM Roles for Service Accounts)..."

ROLE_NAME="3-tier-app-backend-role"

# OIDC Provider for EKS (if not exists)
EKS_CLUSTER_NAME="my-3-tier-cluster"
OIDC_ID=$(aws eks describe-cluster --name "$EKS_CLUSTER_NAME" --region "$REGION" \
    --query 'cluster.identity.oidc.issuer' --output text | cut -d '/' -f 5)

echo "📌 EKS OIDC Provider ID: $OIDC_ID"

# Trust policy for IRSA
TRUST_POLICY=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::$AWS_ACCOUNT_ID:oidc-provider/oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "oidc.eks.$REGION.amazonaws.com/id/$OIDC_ID:sub": "system:serviceaccount:3-tier-app:backend-sa"
        }
      }
    }
  ]
}
EOF
)

# Create role
if aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
    echo "⚠️  Role already exists."
else
    echo "✅ Creating IAM role..."
    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document "$TRUST_POLICY"
fi

# Attach policy to role
echo "📌 Attaching policy to role..."
aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn "arn:aws:iam::$AWS_ACCOUNT_ID:policy/$POLICY_NAME"

ROLE_ARN="arn:aws:iam::$AWS_ACCOUNT_ID:role/$ROLE_NAME"
echo "✅ Role created/updated: $ROLE_ARN"
echo ""

# 5. Output summary
echo "=========================================="
echo "✅ Secrets Manager Setup Complete!"
echo "=========================================="
echo ""
echo "📋 Summary:"
echo "  Secret ARN: $SECRET_ARN"
echo "  IAM Role ARN: $ROLE_ARN"
echo "  Policy Name: $POLICY_NAME"
echo ""
echo "📝 Next steps:"
echo "  1. Update kubernetes/serviceaccount.yaml with:"
echo "     annotations:"
echo "       eks.amazonaws.com/role-arn: $ROLE_ARN"
echo ""
echo "  2. Install External Secrets Operator:"
echo "     helm repo add external-secrets https://charts.external-secrets.io"
echo "     helm install external-secrets external-secrets/external-secrets -n external-secrets-system --create-namespace"
echo ""
echo "  3. Deploy External Secret:"
echo "     kubectl apply -f kubernetes/external-secrets-operator.yaml"
echo ""