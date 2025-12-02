
## ⚙️ Jenkins Configuration Steps

### Step 1: Jenkins Server Setup

```bash
# Install Jenkins
sudo apt-get update
sudo apt-get install -y jenkins openjdk-11-jdk
sudo systemctl start jenkins
sudo systemctl enable jenkins

# Initial setup
# Open http://localhost:8080
# Get admin password: sudo cat /var/lib/jenkins/secrets/initialAdminPassword
# Install recommended plugins
```

### Step 2: Install Required Jenkins Plugins

```groovy
// Install via Jenkins UI: Manage Jenkins > Manage Plugins

Plugins Required:
├─ Pipeline (declarative + scripted)
├─ GitHub
├─ Docker
├─ Docker Pipeline
├─ Kubernetes
├─ AWS Steps
├─ Slack Notification
├─ Email Extension
├─ Blue Ocean (optional - nice UI)
└─ AnsiColor (for colored logs)
```

### Step 3: Configure Jenkins Credentials

```bash
# Go to: Jenkins > Manage Jenkins > Manage Credentials > System

Add these credentials:
┌─────────────────────────────┐
│ 1. Docker Hub               │
├─────────────────────────────┤
│ Credential type: Username   │
│                 password    │
│ ID: docker-username         │
│ Username: your-docker-user  │
│ Password: your-docker-token │
└─────────────────────────────┘

┌─────────────────────────────┐
│ 2. AWS Account ID           │
├─────────────────────────────┤
│ Credential type: Secret text│
│ ID: aws-account-id          │
│ Secret: 123456789012        │
└─────────────────────────────┘

┌─────────────────────────────┐
│ 3. Slack Webhook            │
├─────────────────────────────┤
│ Credential type: Secret text│
│ ID: slack-webhook           │
│ Secret: https://hooks...    │
└─────────────────────────────┘

┌─────────────────────────────┐
│ 4. AWS Credentials          │
├─────────────────────────────┤
│ Credential type: AWS        │
│ Access Key: AKIAIOSFODNN... │
│ Secret Key: wJal...         │
└─────────────────────────────┘
```

### Step 4: Configure Pipeline Job

```groovy
// Jenkins UI: New Item > Pipeline

// Basic Job Configuration:

Name: 3-tier-devops-pipeline
Type: Pipeline

// GitHub Integration:
GitHub project: https://github.com/YOUR_USERNAME/3-tier-devops-project
Webhook: Enabled

// Build Triggers:
GitHub hook trigger for GITscm polling: ✅

// Pipeline:
Definition: Pipeline script from SCM
SCM: Git
Repository URL: https://github.com/YOUR_USERNAME/3-tier-devops-project.git
Branch: */main
Script Path: Jenkinsfile
```

### Step 5: GitHub Webhook Setup

```bash
# GitHub Settings > Developer settings > Personal access tokens

Create token with scopes:
├─ repo (full)
├─ admin:repo_hook
└─ admin:org_hook

# Go to your repository > Settings > Webhooks > Add webhook

Payload URL: http://jenkins-server:8080/github-webhook/
Content type: application/json
Events: Push events
Active: ✅
```

---

## 🔑 Jenkins Secrets Configuration

### Store AWS Credentials Securely

```groovy
// In Jenkinsfile, use credentials plugin:

withCredentials([
    string(credentialsId: 'aws-account-id', variable: 'AWS_ACCOUNT'),
    file(credentialsId: 'aws-credentials', variable: 'AWS_CREDS')
]) {
    sh '''
        export AWS_SHARED_CREDENTIALS_FILE=${AWS_CREDS}
        # Now use AWS CLI
        aws sts get-caller-identity
    '''
}

// Jenkins stores encrypted:
// - In Jenkins home directory: encrypted
// - In memory: during execution only
// - Never in logs or artifacts
```

### Docker Hub Credentials

```groovy
// In Jenkinsfile:

withCredentials([
    usernamePassword(credentialsId: 'docker-hub', 
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS')
]) {
    sh '''
        echo $DOCKER_PASS | docker login -u $DOCKER_USER --password-stdin
    '''
}

// Jenkins masks password in logs automatically
```

---

## 📊 Pipeline Stages Explained

| Stage | Purpose | Tools | Typical Time |
|-------|---------|-------|--------------|
| **Clone** | Get code from git | Git | 10s |
| **Build Backend** | Compile + Docker build | Docker | 2-3m |
| **Build Frontend** | React build + Docker | Docker/npm | 2-3m |
| **Scan** | Security scan | Trivy | 1-2m |
| **Push** | Docker Hub upload | Docker | 1-2m |
| **Deploy** | Update K8s | kubectl | 2-3m |
| **Health** | Verify pods | kubectl | 30s |
| **Tests** | API tests | curl/jest | 1-2m |
| **Monitor** | Check logs | CloudWatch | 30s |
| **Audit** | CloudTrail check | AWS CLI | 30s |

**Total Pipeline Time: 12-18 minutes** ⏱️

---

## ✅ Verification Checklist

```
Before first pipeline run:
─────────────────────────────
- [ ] Jenkinsfile in repository root
- [ ] Git webhook configured
- [ ] Docker Hub credentials added
- [ ] AWS credentials added
- [ ] EKS cluster running
- [ ] IRSA configured
- [ ] AWS Secrets Manager secret created
- [ ] Slack webhook (optional)

During first pipeline run:
─────────────────────────────
- [ ] Build succeeds
- [ ] Images created
- [ ] Images pushed to Docker Hub
- [ ] Deployment updated
- [ ] Pods become ready
- [ ] Health checks pass
- [ ] No secrets in logs
- [ ] No secrets in pod env

After successful pipeline:
─────────────────────────────
- [ ] Frontend accessible at ELB URL
- [ ] Can add/delete users
- [ ] Backend pod logs show success
- [ ] CloudTrail shows secret access
- [ ] Slack notification sent
```

---

## 🚨 Common Issues & Solutions

### Issue 1: Docker Login Fails
```bash
Error: Unable to login to Docker Hub

Solution:
├─ Check Docker Hub token is valid
├─ Check Jenkins credentials are correct
├─ Test locally: echo "$PASS" | docker login -u $USER --password-stdin
└─ Verify docker daemon running: docker ps
```

### Issue 2: kubectl Not Found
```bash
Error: kubectl: command not found

Solution:
├─ Install kubectl on Jenkins machine
├─ Add to PATH or use full path: /usr/local/bin/kubectl
├─ Or install as Jenkins agent
└─ Test: which kubectl
```

### Issue 3: EKS Cluster Not Reachable
```bash
Error: Unable to connect to EKS cluster

Solution:
├─ Check kubeconfig: aws eks update-kubeconfig
├─ Check IAM permissions
├─ Check security groups allow Jenkins IP
├─ Test: kubectl cluster-info
└─ Check: aws ec2 describe-security-groups
```

### Issue 4: Pod Not Ready After Deploy
```bash
Error: Pod stuck in pending/crashloopbackoff

Solution:
├─ Check logs: kubectl logs POD_NAME
├─ Check events: kubectl describe pod POD_NAME
├─ Check IRSA: kubectl describe sa backend-sa
├─ Check secrets: aws secretsmanager describe-secret
└─ Check resources: kubectl top nodes
```

---

## 📈 Advanced: Multi-Environment Pipeline

```groovy
// Deploy to dev, staging, production

pipeline {
    stages {
        stage('Deploy') {
            parallel {
                stage('Dev') {
                    when { branch 'develop' }
                    steps {
                        sh 'kubectl set image... -n dev'
                    }
                }
                stage('Staging') {
                    when { branch 'staging' }
                    steps {
                        sh 'kubectl set image... -n staging'
                    }
                }
                stage('Production') {
                    when { branch 'main' }
                    input {
                        message "Deploy to production?"
                        ok "Deploy"
                    }
                    steps {
                        sh 'kubectl set image... -n production'
                    }
                }
            }
        }
    }
}
```

---

## 🎓 Learning Path

1. **Understand Jenkinsfile syntax** (declarative vs scripted)
2. **Setup Jenkins locally** (docker-compose)
3. **Configure GitHub webhook**
4. **Add Docker Hub credentials**
5. **Add AWS credentials**
6. **Configure EKS access**
7. **Run first pipeline**
8. **Monitor and troubleshoot**
9. **Add additional stages** (tests, security, monitoring)
10. **Setup multi-environment** (dev/stage/prod)

---

## 🚀 You Now Have

✅ Complete 3-tier application
✅ Production-ready secrets management  
✅ Automated CI/CD pipeline
✅ Kubernetes orchestration
✅ AWS integration
✅ Security best practices
✅ Monitoring & observability
✅ Interview-ready portfolio project

**This is enterprise-grade DevOps!** 🏆

---

## 📞 Next: Deploy Your First Build

```bash
# 1. Push code to GitHub
git push origin main

# 2. Jenkins webhook triggers
# 3. Pipeline starts automatically
# 4. Watch logs in Jenkins UI
# 5. Check Blue Ocean for nice UI (if installed)

# Monitor in real-time:
watch -n 5 kubectl get pods -n 3-tier-app

# Once deployed, test:
FRONTEND_URL=$(kubectl get svc frontend-service \
  -n 3-tier-app \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

echo "http://$FRONTEND_URL"
# Open in browser and test!
```

You're ready! 🚀🔐

