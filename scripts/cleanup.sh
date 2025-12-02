#!/bin/bash

# 🧹 Clean up AWS resources
# Usage: ./scripts/cleanup.sh <confirm>

set -e

CONFIRM=${1}

if [ "$CONFIRM" != "yes-delete-everything" ]; then
    echo "⚠️  WARNING: This will DELETE AWS resources!"
    echo ""
    echo "Resources to be deleted:"
    echo "  - EKS cluster and node groups"
    echo "  - AWS Secrets Manager secrets"
    echo "  - IAM roles and policies"
    echo ""
    echo "Usage: ./scripts/cleanup.sh yes-delete-everything"
    exit 1
fi

echo "❌ Deleting resources..."

# 1. Delete Kubernetes cluster
echo "Deleting EKS cluster..."
eksctl delete cluster --name my-3-tier-cluster --region us-east-1 --wait

# 2. Delete secrets
echo "Deleting AWS Secrets Manager..."
aws secretsmanager delete-secret \
    --secret-id "3-tier-app/database" \
    --force-delete-without-recovery

# 3. Delete IAM roles
echo "Deleting IAM roles..."
for role in 3-tier-app-backend-role external-secrets-operator-role; do
    aws iam delete-role --role-name "$role" 2>/dev/null || true
done

# 4. Delete IAM policies
echo "Deleting IAM policies..."
for policy in 3-tier-app-backend-policy external-secrets-operator-policy; do
    aws iam delete-policy --policy-arn "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):policy/$policy" 2>/dev/null || true
done

echo "✅ Cleanup complete"