#  Blue-Green Deployment - Step-by-Step Execution Guide

## Architecture Overview

```
┌─────────────────────────┐         ┌─────────────────────────────┐
│   VPS (88.222.215.237)  │         │     Your Local Machine      │
│                         │         │                             │
│  Jenkins Master         │◄────────┤  Jenkins Agent (worker)     │
│  (Port 8080)            │  JNLP   │  + Docker                   │
│                         │         │  + Minikube (K8s)           │
└─────────────────────────┘         │  + kubectl                  │
                                    │  + Ansible                  │
                                    │  + App Deployment           │
                                    └─────────────────────────────┘
```

---

# PART 1: VPS JENKINS SETUP

## Step 1.1: SSH into VPS

```bash
ssh root@88.222.215.237
```

## Step 1.2: Install Docker on VPS (if not installed)

```bash
# Update system
apt update && apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh

# Verify
docker --version
```

## Step 1.3: Run Jenkins Container

```bash
# Create Jenkins data directory
mkdir -p /root/jenkins_home

# Run Jenkins
docker run -d \
  --name jenkins \
  -p 8080:8080 \
  -p 50000:50000 \
  -v /root/jenkins_home:/var/jenkins_home \
  --restart unless-stopped \
  jenkins/jenkins:lts

# Wait 30 seconds for Jenkins to start
sleep 30

# Get initial admin password
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

**NOTE: COPY THE PASSWORD - You'll need it!**

## Step 1.4: Access Jenkins Web UI

1. Open browser: **http://88.222.215.237:8080**
2. Paste the admin password from above
3. Click **"Install suggested plugins"** (wait 2-3 mins)
4. Create admin user:
   - Username: `admin`
   - Password: `admin123` (or your choice)
   - Full name: `Admin`
   - Email: `hvardhan1024@gmail.com`
5. Keep the Jenkins URL as default, click **Save and Finish**

## Step 1.5: Configure Jenkins Agent Port

1. Go to **Manage Jenkins** → **Security**
2. Under **Agents**, set:
   - TCP port for inbound agents: **Fixed: 50000**
3. Click **Save**

## Step 1.6: Create Agent Node in Jenkins

1. Go to **Manage Jenkins** → **Nodes**
2. Click **New Node**
3. Node name: `local-worker`
4. Select **Permanent Agent** → Click **Create**
5. Configure:
   - **Remote root directory**: `/home/jenkins-agent`
   - **Labels**: `worker-node`
   - **Usage**: Use this node as much as possible
   - **Launch method**: Launch agent by connecting it to the controller
6. Click **Save**
7. **IMPORTANT**: Click on `local-worker` node, then click on the node name again
8. Copy the **secret** shown (long string like `abc123def456...`)

---

# PART 2: LOCAL MACHINE SETUP

## Step 2.1: Install Ansible (Missing on your system)

Open terminal on your LOCAL machine:

```bash
pip3 install ansible kubernetes
```

Verify:

```bash
ansible --version
```

## Step 2.2: Create Jenkins Agent Directory

```bash
mkdir -p ~/jenkins-agent
cd ~/jenkins-agent
```

## Step 2.3: Download and Run Jenkins Agent

```bash
# Download agent JAR
curl -sO http://88.222.215.237:8080/jnlpJars/agent.jar

# Run agent (REPLACE <SECRET> with the secret you copied from Step 1.6)
java -jar agent.jar \
  -url http://88.222.215.237:8080/ \
  -secret 72004e642e3f4f316d988ee8d905ca4feb8396df785f0b58733d061477a2c334 \
  -name "local-worker" \
  -workDir "/home/jenkins-agent"
```

**Keep this terminal running!** Open a new terminal for next steps.

## Step 2.4: Verify Agent Connection

1. Go to Jenkins UI: http://88.222.215.237:8080
2. Go to **Manage Jenkins** → **Nodes**
3. `local-worker` should show as **online** (green icon)

---

# PART 3: START MINIKUBE & SETUP KUBERNETES

## Step 3.1: Start Minikube

In a NEW terminal on your local machine:

```bash
# Start Minikube
minikube start --driver=docker --cpus=2 --memory=4096

# Verify
kubectl get nodes
```

## Step 3.2: Create Kubernetes Namespaces

```bash
kubectl create namespace backend
kubectl create namespace frontend
```

## Step 3.3: Enable Minikube Docker Environment

```bash
# This makes docker commands use Minikube's Docker daemon
eval $(minikube docker-env)

# Verify (should show minikube containers)
docker ps
```

**NOTE: Run this in EVERY new terminal where you build images!**

---

# PART 4: BUILD AND DEPLOY APPLICATION

## Step 4.1: Navigate to Project Directory

```bash
cd "/home/1RV24MC042_harshavardhan_b_r/Documents/Obsidian Vault/RVCE_/misc/devops_EL/devops-el"
```

## Step 4.2: Build Backend v1 (Blue - Healthy Version)

First, let's create v1 of the app. Edit `app.js` temporarily:

```bash
# Create v1 version (healthy)
cat > app_v1.js << 'EOF'
const http = require('http')

const server = http.createServer((req, res) => {
    res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
    res.setHeader('Pragma', 'no-cache');
    res.setHeader('Expires', '0');
    const headers = {
        'Content-Type': 'text/plain',
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type'
    }

    if (req.method === 'OPTIONS') {
        res.writeHead(204, headers)
        return res.end()
    }

    if (req.url === '/health') {
        res.writeHead(200, headers)
        return res.end('OK from v1 (BLUE)!')
    }

    if (req.url === '/api/status') {
        res.writeHead(200, headers)
        return res.end('API Status: OK from v1')
    }

    res.writeHead(200, headers)
    res.end(`Hello from Blue-Green Demo v1 (BLUE)! Time: ${new Date()}`)
})

server.listen(3000, () => console.log('v1 (BLUE) running on port 3000'))
EOF
```

Build v1 image:

```bash
# Make sure you're using Minikube's Docker
eval $(minikube docker-env)

# Build v1
docker build -t devops-el:v1 -f- . << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY app_v1.js app.js
EXPOSE 3000
CMD ["node", "app.js"]
EOF

# Verify image exists
docker images | grep devops-el
```

## Step 4.3: Build Backend v2 (Green - Buggy Version for Demo)

```bash
# Create v2 version (buggy - returns 400 on /api/status)
cat > app_v2.js << 'EOF'
const http = require('http')

const server = http.createServer((req, res) => {
    res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
    res.setHeader('Pragma', 'no-cache');
    res.setHeader('Expires', '0');
    const headers = {
        'Content-Type': 'text/plain',
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type'
    }

    if (req.method === 'OPTIONS') {
        res.writeHead(204, headers)
        return res.end()
    }

    if (req.url === '/health') {
        res.writeHead(200, headers)
        return res.end('OK from v2 (GREEN)!')
    }

    // BUG: Returns 400 error to trigger rollback!
    if (req.url === '/api/status') {
        res.writeHead(400, headers)
        return res.end('ERROR! Bug in v2 - API broken!')
    }

    res.writeHead(200, headers)
    res.end(`Hello from Blue-Green Demo v2 (GREEN)! Time: ${new Date()}`)
})

server.listen(3000, () => console.log('v2 (GREEN) running on port 3000'))
EOF

# Build v2
docker build -t devops-el:v2 -f- . << 'EOF'
FROM node:18-alpine
WORKDIR /app
COPY app_v2.js app.js
EXPOSE 3000
CMD ["node", "app.js"]
EOF

# Verify both images exist
docker images | grep devops-el
```

## Step 4.4: Build Frontend Image

```bash
cd frontend

# Build frontend
docker build -t frontend:v1 .

cd ..
```

## Step 4.5: Deploy to Kubernetes (Blue Environment)

```bash
# Apply the manifests
kubectl apply -f k8s-manifests.yaml

# Check deployments
kubectl get deployments -n backend
kubectl get deployments -n frontend

# Check pods
kubectl get pods -n backend
kubectl get pods -n frontend
```

## Step 4.6: Expose Services and Get URLs

```bash
# Get backend URL
minikube service devops-el-lb -n backend --url

# Get frontend URL
minikube service frontend-lb -n frontend --url
```

**NOTE: NOTE THE URLs! Example:**

- Backend: `http://192.168.49.2:31234`
- Frontend: `http://192.168.49.2:31235`

http://192.168.49.2:30080
http://192.168.49.2:30081

## Step 4.7: Update Frontend with Backend URL

Edit `frontend/index.html` and update the `BACKEND_URL`:

```javascript
const BACKEND_URL = "http://192.168.49.2:XXXXX" // Use YOUR backend URL from above
```

Then rebuild and redeploy frontend:

```bash
eval $(minikube docker-env)
cd frontend
docker build -t frontend:v1 .
kubectl rollout restart deployment/frontend-blue -n frontend
cd ..
```

## Step 4.8: Test Initial Setup

```bash
# Get backend URL
BACKEND_URL=$(minikube service devops-el-lb -n backend --url)

# Test endpoints
curl $BACKEND_URL/
curl $BACKEND_URL/health
curl $BACKEND_URL/api/status

# Open frontend in browser
minikube service frontend-lb -n frontend
```

You should see:

- "Hello from Blue-Green Demo v1 (BLUE)!"
- Health: OK
- API Status: OK

---

# PART 5: DEMONSTRATE BLUE-GREEN DEPLOYMENT

## Step 5.1: Current State (Blue Active)

```bash
# Verify blue is active
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}'
# Should output: blue
```

## Step 5.2: Deploy v2 to Green (Without Switching Traffic)

```bash
# Scale up green deployment with v2 image
kubectl set image deployment/devops-el-green devops-el=devops-el:v2 -n backend
kubectl scale deployment/devops-el-green --replicas=1 -n backend

# Wait for green to be ready
kubectl rollout status deployment/devops-el-green -n backend

# Verify both are running
kubectl get pods -n backend
```

## Step 5.3: Test Green Environment Directly (Before Switch)

```bash
# Get green pod name
GREEN_POD=$(kubectl get pods -n backend -l color=green -o jsonpath='{.items[0].metadata.name}')

# Port forward to test green directly
kubectl port-forward $GREEN_POD 3001:3000 -n backend &

# Test green (in another terminal)
curl http://localhost:3001/
curl http://localhost:3001/health
curl http://localhost:3001/api/status  # This will return 400 error!

# Stop port forward
pkill -f "port-forward.*3001"
```

## Step 5.4: Switch Traffic to Green (The Blue-Green Switch!)

```bash
# SWITCH TRAFFIC FROM BLUE TO GREEN
kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"green"}}}'

echo "GREEN: Traffic switched to GREEN!"

# Verify
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}'
```

**Now refresh the frontend in browser - you'll see v2 (GREEN) with API ERROR!**

## Step 5.5: Monitor and Auto-Rollback

```bash
# Run the monitor script
chmod +x monitor.sh
./monitor.sh
```

Or run monitoring manually:

```bash
BACKEND_URL=$(minikube service devops-el-lb -n backend --url)
error_count=0

for i in {1..3}; do
  echo "Check $i/3..."
  response=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
  echo "Response: $response"
  if [ "$response" != "200" ]; then
    ((error_count++))
    echo "FAILED: Error detected! Count: $error_count"
  fi
  sleep 5
done

if [ $error_count -gt 1 ]; then
  echo "RED: Too many errors! Rolling back to BLUE..."
  kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"blue"}}}'
  kubectl scale deployment/devops-el-green --replicas=0 -n backend
  echo "DONE: Rollback complete! Blue is active."
fi
```

## Step 5.6: Verify Rollback

```bash
# Check service selector
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}'
# Should output: blue

# Test endpoints again
BACKEND_URL=$(minikube service devops-el-lb -n backend --url)
curl $BACKEND_URL/
curl $BACKEND_URL/api/status
```

**Refresh frontend - back to healthy v1 (BLUE)!**

---

# PART 6: JENKINS PIPELINE (OPTIONAL - FOR FULL AUTOMATION)

## Step 6.1: Create Pipeline Job in Jenkins

1. Go to http://88.222.215.237:8080
2. Click **New Item**
3. Name: `blue-green-pipeline`
4. Select **Pipeline** → Click **OK**

## Step 6.2: Configure Pipeline

In the Pipeline section, select **Pipeline script** and paste:

```groovy
pipeline {
    agent {
        label 'worker-node'
    }

    stages {
        stage('Check Environment') {
            steps {
                sh 'docker --version'
                sh 'kubectl get nodes'
                sh 'minikube status'
            }
        }

        stage('Build v2 Image') {
            steps {
                sh '''
                    eval $(minikube docker-env)
                    cd "/home/1RV24MC042_harshavardhan_b_r/Documents/Obsidian Vault/RVCE_/misc/devops_EL/devops-el"
                    docker build -t devops-el:v2 -f- . << 'DOCKERFILE'
FROM node:18-alpine
WORKDIR /app
COPY app_v2.js app.js
EXPOSE 3000
CMD ["node", "app.js"]
DOCKERFILE
                '''
            }
        }

        stage('Deploy to Green') {
            steps {
                sh '''
                    kubectl set image deployment/devops-el-green devops-el=devops-el:v2 -n backend
                    kubectl scale deployment/devops-el-green --replicas=1 -n backend
                    kubectl rollout status deployment/devops-el-green -n backend
                '''
            }
        }

        stage('Switch Traffic to Green') {
            steps {
                sh 'kubectl patch svc devops-el-lb -n backend -p \'{"spec":{"selector":{"color":"green"}}}\''
                echo 'GREEN: Traffic switched to GREEN!'
            }
        }

        stage('Monitor Health') {
            steps {
                sh '''
                    BACKEND_URL=$(minikube service devops-el-lb -n backend --url)
                    error_count=0

                    for i in 1 2 3; do
                        echo "Health check $i/3..."
                        response=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
                        echo "Response code: $response"
                        if [ "$response" != "200" ]; then
                            error_count=$((error_count + 1))
                        fi
                        sleep 5
                    done

                    if [ $error_count -gt 1 ]; then
                        echo "FAILED: Errors detected! Triggering rollback..."
                        exit 1
                    fi
                    echo "DONE: All checks passed!"
                '''
            }
        }
    }

    post {
        failure {
            sh '''
                echo "RED: Rolling back to BLUE..."
                kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"blue"}}}'
                kubectl scale deployment/devops-el-green --replicas=0 -n backend
                echo "DONE: Rollback complete!"
            '''
        }
        success {
            sh '''
                echo "GREEN: Deployment successful! Green is now live."
                kubectl scale deployment/devops-el-blue --replicas=0 -n backend
            '''
        }
    }
}
```

3. Click **Save**
4. Click **Build Now** to run the pipeline

---

# PART 7: QUICK DEMO SCRIPT (ONE-CLICK DEMO)

Save this as `demo.sh` and run it for a quick demonstration:

```bash
#!/bin/bash
set -e

echo "=========================================="
echo " BLUE-GREEN DEPLOYMENT DEMO"
echo "=========================================="

cd "/home/1RV24MC042_harshavardhan_b_r/Documents/Obsidian Vault/RVCE_/misc/devops_EL/devops-el"

# Setup Minikube Docker env
eval $(minikube docker-env)

BACKEND_URL=$(minikube service devops-el-lb -n backend --url 2>/dev/null)

echo ""
echo " Current State: BLUE (v1)"
echo "Backend URL: $BACKEND_URL"
echo ""

echo "Testing BLUE environment..."
curl -s $BACKEND_URL/
echo ""
curl -s $BACKEND_URL/api/status
echo ""
echo ""

read -p "Press ENTER to deploy v2 to GREEN..."

echo " Deploying v2 to GREEN..."
kubectl set image deployment/devops-el-green devops-el=devops-el:v2 -n backend
kubectl scale deployment/devops-el-green --replicas=1 -n backend
kubectl rollout status deployment/devops-el-green -n backend

echo ""
read -p "Press ENTER to switch traffic to GREEN..."

echo " Switching traffic to GREEN..."
kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"green"}}}'

echo ""
echo "GREEN: Traffic now going to GREEN (v2)!"
echo "Testing GREEN environment..."
curl -s $BACKEND_URL/
echo ""
echo "API Status (will fail):"
curl -s -w "\nHTTP Code: %{http_code}\n" $BACKEND_URL/api/status
echo ""

read -p "Press ENTER to run health monitoring (will trigger rollback)..."

echo ""
echo " Running health checks..."
error_count=0
for i in 1 2 3; do
    echo "Check $i/3..."
    response=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
    if [ "$response" != "200" ]; then
        ((error_count++))
        echo "  FAILED: Failed (HTTP $response)"
    else
        echo "  DONE: OK"
    fi
    sleep 3
done

echo ""
echo "Errors detected: $error_count/3"

if [ $error_count -gt 1 ]; then
    echo ""
    echo "RED: ROLLBACK TRIGGERED!"
    kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"blue"}}}'
    kubectl scale deployment/devops-el-green --replicas=0 -n backend
    echo ""
    echo "DONE: Rolled back to BLUE!"
fi

echo ""
echo "Final state:"
curl -s $BACKEND_URL/
echo ""
curl -s $BACKEND_URL/api/status
echo ""

echo ""
echo "=========================================="
echo "DONE: DEMO COMPLETE!"
echo "=========================================="
```

---

# TROUBLESHOOTING

## Issue: Jenkins agent won't connect

```bash
# Check if port 50000 is open on VPS
# On VPS, check firewall
ufw allow 50000
ufw allow 8080
```

## Issue: Images not found in Minikube

```bash
# Make sure to run this BEFORE building
eval $(minikube docker-env)
```

## Issue: Service URL not accessible

```bash
# Use minikube tunnel in a separate terminal
minikube tunnel
```

## Issue: Pods stuck in ImagePullBackOff

```bash
# Images must be built inside Minikube's Docker
eval $(minikube docker-env)
docker build -t devops-el:v1 .

# Or set imagePullPolicy to Never in manifests
```

## Reset Everything

```bash
kubectl delete -f k8s-manifests.yaml
kubectl delete namespace backend frontend
minikube stop
minikube delete
```

---

# SUMMARY CHECKLIST

- [ ] VPS: Jenkins running on http://88.222.215.237:8080
- [ ] Local: Jenkins agent connected
- [ ] Local: Minikube running
- [ ] Local: Namespaces created (backend, frontend)
- [ ] Local: Images built (devops-el:v1, devops-el:v2, frontend:v1)
- [ ] Local: K8s manifests applied
- [ ] Local: Services accessible via minikube service URLs
- [ ] Demo: Blue (v1) working
- [ ] Demo: Switch to Green (v2)
- [ ] Demo: Monitoring detects failure
- [ ] Demo: Auto-rollback to Blue

**Total Demo Time: ~10 minutes**
