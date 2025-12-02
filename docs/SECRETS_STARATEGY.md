# 🔐 Secrets Management Strategy

## Overview

This project implements a **zero-secret-exposure** strategy:

- **Local Development**: Secrets in `.env` file (gitignored)
- **Production**: Secrets in AWS Secrets Manager (never in code)
- **Kubernetes**: IRSA (IAM Roles for Service Accounts) + External Secrets Operator
- **Application**: Reads from AWS Secrets Manager at runtime

## Security Principles

### 1. Never Commit Secrets
```bash
# ✅ CORRECT
.gitignore contains: .env

# ❌ WRONG
Committing .env to git
```

### 2. Local Development
```bash
# .env file (gitignored)
DB_HOST=localhost
DB_PASSWORD=LocalDevPassword123!
```

### 3. Production on AWS
```yaml
# No secrets in pod environment
# Instead, use AWS Secrets Manager + IRSA
# Application fetches secrets at runtime
```

## Implementation Details

### Local Flow
```
Docker Compose
    ↓
Reads .env file
    ↓
Passes to container as ENV vars
    ↓
Application reads from process.env
```

### Production Flow
```
Pod starts (IRSA enabled)
    ↓
AWS credentials auto-injected
    ↓
Application calls AWS Secrets Manager
    ↓
External Secrets Operator syncs to K8s Secret
    ↓
Application reads secret at runtime
```

## Verification

### Check Secrets Are NOT in Pod Environment
```bash
kubectl exec POD_NAME -n 3-tier-app -- env | grep DB_
# Should return nothing!
```

### Check Application Reads from AWS Secrets Manager
```bash
kubectl logs POD_NAME -n 3-tier-app
# Should show: "Successfully fetched secrets from AWS Secrets Manager"
```

### Check Kubernetes Secret Exists
```bash
kubectl get secret 3-tier-db-secret -n 3-tier-app
# Secret should exist but not in pod environment
```

## Rotate Secrets

### Update in AWS Secrets Manager
```bash
aws secretsmanager update-secret \
    --secret-id "3-tier-app/database" \
    --secret-string '{"db_password":"NewPassword","...":"..."}'
```

### Restart Pods (to pick up new secrets)
```bash
kubectl rollout restart deployment/backend -n 3-tier-app
```

## Troubleshooting

### Pods Can't Access Secrets
```bash
# Check IRSA setup
kubectl describe serviceaccount backend-sa -n 3-tier-app
# Should have: eks.amazonaws.com/role-arn annotation

# Check IAM role
aws iam list-attached-role-policies --role-name 3-tier-app-backend-role
# Should have: 3-tier-app-backend-policy attached
```

### External Secrets Not Syncing
```bash
# Check External Secrets Operator
kubectl get externalsecret -n 3-tier-app -o yaml

# Check operator logs
kubectl logs -n external-secrets-system -l app=external-secrets
```

## Best Practices

1. ✅ Use AWS Secrets Manager in production
2. ✅ Use IRSA for pod authentication
3. ✅ Rotate secrets regularly
4. ✅ Use External Secrets Operator for sync
5. ✅ Never commit .env files
6. ✅ Audit secret access in CloudTrail

## References

- AWS Secrets Manager: https://docs.aws.amazon.com/secretsmanager/
- IRSA: https://docs.aws.amazon.com/eks/latest/userguide/iam-roles-for-service-accounts.html
- External Secrets Operator: https://external-secrets.io/