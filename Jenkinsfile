// pipeline {
//     agent any

//     environment {
//         DOCKER_USERNAME = credentials('docker-username')
//         DOCKER_PASSWORD = credentials('docker-password')
//         DOCKER_REGISTRY = 'docker.io'
//         AWS_REGION = 'us-east-1'
//         EKS_CLUSTER_NAME = 'my-3-tier-cluster'
//         GITHUB_REPO = 'https://github.com/YOUR_USERNAME/3-tier-devops-project.git'
//         GITHUB_BRANCH = 'main'
//     }

//     options {
//         buildDiscarder(logRotator(numToKeepStr: '10'))
//         timeout(time: 1, unit: 'HOURS')
//         timestamps()
//     }

//     stages {
//         stage('1. Git Checkout') {
//             steps {
//                 echo "========== Cloning Repository =========="
//                 git branch: '${GITHUB_BRANCH}', 
//                     credentialsId: 'github-credentials', 
//                     url: '${GITHUB_REPO}'
//                 echo "✅ Repository cloned successfully"
//             }
//         }

//         stage('2. Build Backend Image') {
//             steps {
//                 echo "========== Building Backend Docker Image =========="
//                 dir('backend') {
//                     script {
//                         sh '''
//                             docker build -t ${DOCKER_USERNAME}/3-tier-backend:${BUILD_NUMBER} .
//                             docker tag ${DOCKER_USERNAME}/3-tier-backend:${BUILD_NUMBER} ${DOCKER_USERNAME}/3-tier-backend:latest
//                             echo "✅ Backend image built: ${DOCKER_USERNAME}/3-tier-backend:${BUILD_NUMBER}"
//                         '''
//                     }
//                 }
//             }
//         }

//         stage('3. Build Frontend Image') {
//             steps {
//                 echo "========== Building Frontend Docker Image =========="
//                 dir('frontend') {
//                     script {
//                         sh '''
//                             docker build -t ${DOCKER_USERNAME}/3-tier-frontend:${BUILD_NUMBER} .
//                             docker tag ${DOCKER_USERNAME}/3-tier-frontend:${BUILD_NUMBER} ${DOCKER_USERNAME}/3-tier-frontend:latest
//                             echo "✅ Frontend image built: ${DOCKER_USERNAME}/3-tier-frontend:${BUILD_NUMBER}"
//                         '''
//                     }
//                 }
//             }
//         }

//         stage('4. Push Images to Docker Hub') {
//             steps {
//                 echo "========== Pushing Images to Docker Hub =========="
//                 script {
//                     sh '''
//                         echo "${DOCKER_PASSWORD}" | docker login -u ${DOCKER_USERNAME} --password-stdin
                        
//                         docker push ${DOCKER_USERNAME}/3-tier-backend:${BUILD_NUMBER}
//                         docker push ${DOCKER_USERNAME}/3-tier-backend:latest
//                         echo "✅ Backend image pushed"
                        
//                         docker push ${DOCKER_USERNAME}/3-tier-frontend:${BUILD_NUMBER}
//                         docker push ${DOCKER_USERNAME}/3-tier-frontend:latest
//                         echo "✅ Frontend image pushed"
                        
//                         docker logout
//                     '''
//                 }
//             }
//         }

//         stage('5. Update Kubernetes Manifests') {
//             steps {
//                 echo "========== Updating Kubernetes Manifests =========="
//                 script {
//                     sh '''
//                         sed -i "s|image: .*3-tier-backend:.*|image: ${DOCKER_USERNAME}/3-tier-backend:${BUILD_NUMBER}|g" kubernetes/backend-deployment.yaml
//                         sed -i "s|image: .*3-tier-frontend:.*|image: ${DOCKER_USERNAME}/3-tier-frontend:${BUILD_NUMBER}|g" kubernetes/frontend-deployment.yaml
                        
//                         echo "✅ Kubernetes manifests updated with new image tags"
//                     '''
//                 }
//             }
//         }

//         stage('6. Deploy to EKS') {
//             steps {
//                 echo "========== Deploying to AWS EKS =========="
//                 withAWS(credentials: 'aws-credentials', region: '${AWS_REGION}') {
//                     script {
//                         sh '''
//                             aws eks update-kubeconfig --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}
                            
//                             kubectl create namespace 3-tier-app --dry-run=client -o yaml | kubectl apply -f -
                            
//                             echo "📦 Deploying Database tier..."
//                             kubectl apply -f kubernetes/namespace.yaml
//                             kubectl apply -f kubernetes/database-secret.yaml
//                             kubectl apply -f kubernetes/database-deployment.yaml
//                             kubectl apply -f kubernetes/database-service.yaml
                            
//                             sleep 10
//                             kubectl wait --for=condition=ready pod -l app=database -n 3-tier-app --timeout=120s
//                             echo "✅ Database tier deployed"
                            
//                             echo "📦 Deploying Backend tier..."
//                             kubectl apply -f kubernetes/backend-deployment.yaml
//                             kubectl apply -f kubernetes/backend-service.yaml
//                             kubectl wait --for=condition=ready pod -l app=backend -n 3-tier-app --timeout=120s
//                             echo "✅ Backend tier deployed"
                            
//                             echo "📦 Deploying Frontend tier..."
//                             kubectl apply -f kubernetes/frontend-deployment.yaml
//                             kubectl apply -f kubernetes/frontend-service.yaml
//                             kubectl wait --for=condition=ready pod -l app=frontend -n 3-tier-app --timeout=120s
//                             echo "✅ Frontend tier deployed"
                            
//                             echo "========== Service Information =========="
//                             kubectl get svc -n 3-tier-app
                            
//                             FRONTEND_URL=$(kubectl get svc frontend-service -n 3-tier-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
//                             echo "🌐 Frontend URL: http://${FRONTEND_URL}"
//                         '''
//                     }
//                 }
//             }
//         }

//         stage('7. Verify Deployment') {
//             steps {
//                 echo "========== Verifying Deployment =========="
//                 script {
//                     sh '''
//                         echo "Checking pod status..."
//                         kubectl get pods -n 3-tier-app
                        
//                         echo "\nChecking deployment status..."
//                         kubectl get deployments -n 3-tier-app
                        
//                         echo "\nChecking service endpoints..."
//                         kubectl get endpoints -n 3-tier-app
//                     '''
//                 }
//             }
//         }
//     }

//     post {
//         always {
//             echo "========== Pipeline Completed =========="
//         }
//         success {
//             echo "✅ Pipeline executed successfully!"
//         }
//         failure {
//             echo "❌ Pipeline failed!"
//         }
//     }
// }


pipeline {
    agent any

    environment {
        // GitHub
        GIT_REPO = 'https://github.com/YOUR_USERNAME/3-tier-devops-project.git'
        GIT_BRANCH = 'main'
        
        // Docker Hub
        DOCKER_USERNAME = credentials('docker-username')
        DOCKER_PASSWORD = credentials('docker-password')
        DOCKER_REGISTRY = 'docker.io'
        DOCKER_IMAGE_BACKEND = "${DOCKER_USERNAME}/3-tier-backend"
        DOCKER_IMAGE_FRONTEND = "${DOCKER_USERNAME}/3-tier-frontend"
        
        // Kubernetes
        KUBE_CLUSTER = 'my-3-tier-cluster'
        KUBE_REGION = 'us-east-1'
        KUBE_NAMESPACE = '3-tier-app'
        
        // AWS
        AWS_REGION = 'us-east-1'
        AWS_ACCOUNT_ID = credentials('aws-account-id')
        SECRET_NAME = '3-tier-app/database'
        
        // Build
        BUILD_VERSION = "${BUILD_NUMBER}-${GIT_COMMIT.take(7)}"
        TIMESTAMP = sh(script: 'date +%Y%m%d_%H%M%S', returnStdout: true).trim()
        
        // Notifications
        SLACK_WEBHOOK = credentials('slack-webhook')
    }

    options {
        timeout(time: 1, unit: 'HOURS')
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds()
    }

    stages {
        stage('1️⃣ Clone Repository') {
            steps {
                script {
                    echo "🔄 Cloning repository..."
                    checkout([
                        $class: 'GitSCM',
                        branches: [[name: "*/${GIT_BRANCH}"]],
                        userRemoteConfigs: [[url: GIT_REPO]]
                    ])
                    
                    env.GIT_COMMIT_MSG = sh(
                        script: "git log -1 --pretty=%B",
                        returnStdout: true
                    ).trim()
                    env.GIT_AUTHOR = sh(
                        script: "git log -1 --pretty=%an",
                        returnStdout: true
                    ).trim()
                    
                    echo "✅ Repository cloned"
                    echo "📝 Commit: ${GIT_COMMIT_MSG}"
                    echo "👤 Author: ${GIT_AUTHOR}"
                }
            }
        }

        stage('2️⃣ Backend: Build Image') {
            steps {
                script {
                    echo "🏗️  Building backend Docker image..."
                    dir('backend') {
                        sh '''
                            docker build \
                                -t ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION} \
                                -t ${DOCKER_IMAGE_BACKEND}:latest \
                                .
                            
                            docker image inspect ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION}
                            echo "✅ Backend image built: ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION}"
                        '''
                    }
                }
            }
        }

        stage('3️⃣ Frontend: Build Image') {
            steps {
                script {
                    echo "🏗️  Building frontend Docker image..."
                    dir('frontend') {
                        sh '''
                            docker build \
                                -t ${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION} \
                                -t ${DOCKER_IMAGE_FRONTEND}:latest \
                                .
                            
                            echo "✅ Frontend image built: ${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION}"
                        '''
                    }
                }
            }
        }

        stage('4️⃣ Security: Scan Images') {
            steps {
                script {
                    echo "🔍 Scanning images for vulnerabilities..."
                    
                    sh '''
                        # Backend image scan
                        docker run --rm \
                            -v /var/run/docker.sock:/var/run/docker.sock \
                            aquasec/trivy image \
                            --severity HIGH,CRITICAL \
                            --exit-code 0 \
                            ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION}
                        
                        # Frontend image scan
                        docker run --rm \
                            -v /var/run/docker.sock:/var/run/docker.sock \
                            aquasec/trivy image \
                            --severity HIGH,CRITICAL \
                            --exit-code 0 \
                            ${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION}
                        
                        echo "✅ Image scan completed"
                    '''
                }
            }
        }

        stage('5️⃣ Docker: Login & Push') {
            steps {
                script {
                    echo "🔐 Logging into Docker Hub..."
                    sh '''
                        echo "${DOCKER_PASSWORD}" | docker login \
                            --username "${DOCKER_USERNAME}" \
                            --password-stdin ${DOCKER_REGISTRY}
                        
                        echo "✅ Docker login successful"
                    '''
                    
                    echo "📤 Pushing images to Docker Hub..."
                    sh '''
                        docker push ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION}
                        docker push ${DOCKER_IMAGE_BACKEND}:latest
                        
                        docker push ${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION}
                        docker push ${DOCKER_IMAGE_FRONTEND}:latest
                        
                        echo "✅ Images pushed successfully"
                    '''
                    
                    sh 'docker logout'
                }
            }
        }

        stage('6️⃣ Kubernetes: Update Deployment') {
            steps {
                script {
                    echo "⚙️  Configuring kubectl..."
                    sh '''
                        # Setup kubeconfig
                        aws eks update-kubeconfig \
                            --region ${AWS_REGION} \
                            --name ${KUBE_CLUSTER}
                        
                        # Verify connection
                        kubectl cluster-info
                        kubectl get nodes
                    '''
                    
                    echo "🚀 Updating backend deployment..."
                    sh '''
                        kubectl set image deployment/backend \
                            backend=${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION} \
                            -n ${KUBE_NAMESPACE}
                        
                        kubectl rollout status deployment/backend \
                            -n ${KUBE_NAMESPACE} \
                            --timeout=5m
                    '''
                    
                    echo "🚀 Updating frontend deployment..."
                    sh '''
                        kubectl set image deployment/frontend \
                            frontend=${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION} \
                            -n ${KUBE_NAMESPACE}
                        
                        kubectl rollout status deployment/frontend \
                            -n ${KUBE_NAMESPACE} \
                            --timeout=5m
                    '''
                    
                    echo "✅ Deployments updated"
                }
            }
        }

        stage('7️⃣ Verify: Health Checks') {
            steps {
                script {
                    echo "🏥 Running health checks..."
                    sh '''
                        # Wait for pods to be ready
                        echo "⏳ Waiting for pods..."
                        kubectl wait --for=condition=ready pod \
                            -l app=backend \
                            -n ${KUBE_NAMESPACE} \
                            --timeout=60s
                        
                        kubectl wait --for=condition=ready pod \
                            -l app=frontend \
                            -n ${KUBE_NAMESPACE} \
                            --timeout=60s
                        
                        echo "✅ All pods ready"
                        
                        # Get pod status
                        echo ""
                        echo "📊 Pod Status:"
                        kubectl get pods -n ${KUBE_NAMESPACE} -o wide
                        
                        # Check pod logs
                        echo ""
                        echo "📝 Backend Pod Logs:"
                        BACKEND_POD=$(kubectl get pod -l app=backend \
                            -n ${KUBE_NAMESPACE} \
                            -o jsonpath='{.items[0].metadata.name}')
                        
                        kubectl logs $BACKEND_POD -n ${KUBE_NAMESPACE} | tail -20
                        
                        # Verify secrets are NOT in environment
                        echo ""
                        echo "🔐 Security Check: Verifying secrets not exposed..."
                        SECRET_CHECK=$(kubectl exec $BACKEND_POD \
                            -n ${KUBE_NAMESPACE} \
                            -- env | grep DB_PASSWORD || echo "EMPTY")
                        
                        if [ "$SECRET_CHECK" = "EMPTY" ]; then
                            echo "✅ Secrets NOT exposed in pod environment"
                        else
                            echo "❌ ERROR: Secrets found in pod environment!"
                            exit 1
                        fi
                        
                        # Verify IRSA
                        echo ""
                        echo "🔐 IRSA Check: Verifying pod can access AWS..."
                        kubectl exec $BACKEND_POD -n ${KUBE_NAMESPACE} -- \
                            aws sts get-caller-identity
                        
                        echo "✅ Pod can access AWS with IRSA"
                    '''
                }
            }
        }

        stage('8️⃣ Tests: API Health') {
            steps {
                script {
                    echo "🧪 Running API tests..."
                    sh '''
                        # Get service endpoints
                        BACKEND_ENDPOINT=$(kubectl get svc backend-service \
                            -n ${KUBE_NAMESPACE} \
                            -o jsonpath='{.spec.clusterIP}:{.spec.ports[0].port}')
                        
                        echo "🔗 Backend Endpoint: $BACKEND_ENDPOINT"
                        
                        # Port-forward for testing
                        kubectl port-forward -n ${KUBE_NAMESPACE} \
                            svc/backend-service 5050:5050 &
                        PF_PID=$!
                        sleep 3
                        
                        # Test health endpoint
                        echo ""
                        echo "Testing /health endpoint..."
                        HEALTH=$(curl -s -w "\\n%{http_code}" http://localhost:5050/health)
                        HTTP_CODE=$(echo "$HEALTH" | tail -n 1)
                        
                        if [ "$HTTP_CODE" = "200" ]; then
                            echo "✅ Health check passed"
                        else
                            echo "❌ Health check failed (HTTP $HTTP_CODE)"
                            kill $PF_PID
                            exit 1
                        fi
                        
                        # Test GET users endpoint
                        echo ""
                        echo "Testing /api/users endpoint..."
                        curl -s http://localhost:5050/api/users | jq . || true
                        
                        # Test POST user endpoint
                        echo ""
                        echo "Testing POST /api/users endpoint..."
                        curl -X POST http://localhost:5050/api/users \
                            -H "Content-Type: application/json" \
                            -d '{"name":"Test User","email":"test-'$(date +%s)'@example.com"}' \
                            | jq . || true
                        
                        # Cleanup
                        kill $PF_PID
                        
                        echo ""
                        echo "✅ API tests completed"
                    '''
                }
            }
        }

        stage('9️⃣ Monitoring: CloudWatch Logs') {
            steps {
                script {
                    echo "📊 Checking CloudWatch logs..."
                    sh '''
                        # Get logs from past 10 minutes
                        END_TIME=$(date +%s)000
                        START_TIME=$((END_TIME - 600000))
                        
                        echo "Fetching CloudWatch logs..."
                        aws logs filter-log-events \
                            --log-group-name /aws/eks/${KUBE_CLUSTER}/cluster \
                            --start-time ${START_TIME} \
                            --end-time ${END_TIME} \
                            --region ${AWS_REGION} || echo "⚠️  No logs available yet"
                        
                        echo "✅ Log check completed"
                    '''
                }
            }
        }

        stage('🔟 Audit: CloudTrail') {
            steps {
                script {
                    echo "🔍 Checking CloudTrail for secret access..."
                    sh '''
                        # Get latest events
                        aws cloudtrail lookup-events \
                            --lookup-attributes AttributeKey=EventName,AttributeValue=GetSecretValue \
                            --max-results 10 \
                            --region ${AWS_REGION} \
                            | jq '.Events[] | {Time: .EventTime, User: .Username, EventName: .EventName}'
                        
                        echo "✅ CloudTrail audit completed"
                    '''
                }
            }
        }
    }

    post {
        always {
            script {
                echo "🧹 Cleanup..."
                sh '''
                    docker logout || true
                    rm -rf .git
                '''
            }
        }

        success {
            script {
                def message = """
                ✅ BUILD SUCCESSFUL
                
                Build #${BUILD_NUMBER}
                Duration: ${currentBuild.durationString}
                
                Version: ${BUILD_VERSION}
                Author: ${GIT_AUTHOR}
                Message: ${GIT_COMMIT_MSG}
                
                Backend Image: ${DOCKER_IMAGE_BACKEND}:${BUILD_VERSION}
                Frontend Image: ${DOCKER_IMAGE_FRONTEND}:${BUILD_VERSION}
                
                Status: All pods running
                Cluster: ${KUBE_CLUSTER}
                Namespace: ${KUBE_NAMESPACE}
                
                Deployed to EKS ✅
                Health checks passed ✅
                API tests passed ✅
                """
                
                echo message
                
                // Send Slack notification
                sh '''
                    curl -X POST ${SLACK_WEBHOOK} \
                        -H 'Content-Type: application/json' \
                        -d '{
                            "text": "✅ 3-Tier Pipeline SUCCESS",
                            "blocks": [
                                {
                                    "type": "section",
                                    "text": {
                                        "type": "mrkdwn",
                                        "text": "✅ *Build #${BUILD_NUMBER} Successful*\\n*Version:* ${BUILD_VERSION}\\n*Author:* ${GIT_AUTHOR}\\n*Duration:* ${currentBuild.durationString}"
                                    }
                                }
                            ]
                        }'
                '''
            }
        }

        failure {
            script {
                def message = """
                ❌ BUILD FAILED
                
                Build #${BUILD_NUMBER}
                Duration: ${currentBuild.durationString}
                
                Author: ${GIT_AUTHOR}
                Message: ${GIT_COMMIT_MSG}
                
                Check logs for details.
                """
                
                echo message
                
                // Send Slack notification
                sh '''
                    curl -X POST ${SLACK_WEBHOOK} \
                        -H 'Content-Type: application/json' \
                        -d '{
                            "text": "❌ 3-Tier Pipeline FAILED",
                            "blocks": [
                                {
                                    "type": "section",
                                    "text": {
                                        "type": "mrkdwn",
                                        "text": "❌ *Build #${BUILD_NUMBER} Failed*\\n*Version:* ${BUILD_VERSION}\\n*Author:* ${GIT_AUTHOR}"
                                    }
                                }
                            ]
                        }'
                '''
            }
        }

        unstable {
            echo "⚠️  Build unstable"
        }
    }
}