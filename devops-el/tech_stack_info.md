# Blue-Green Deployment - Technology Stack Guide

## Project Overview

### What is This Project?

This project demonstrates **Blue-Green Deployment**, a software release strategy that reduces downtime and risk by running two identical production environments called "Blue" and "Green".

- **Blue Environment**: The current live/production version serving users
- **Green Environment**: The new version being prepared for release

The deployment process:

1. Deploy new version to the idle environment (Green)
2. Test the new version
3. Switch traffic from Blue to Green
4. If issues occur, instantly switch back to Blue (rollback)

### Why is Blue-Green Deployment Required?

1. **Zero Downtime**: Users never experience service interruption during updates
2. **Instant Rollback**: If the new version has bugs, switch back in seconds
3. **Reduced Risk**: Test in production-like environment before going live
4. **Confidence**: Deploy with safety net - old version is always ready

### Other Deployment Strategies

| Strategy               | Description                                                      | Use Case                         |
| ---------------------- | ---------------------------------------------------------------- | -------------------------------- |
| **Rolling Deployment** | Gradually replace old instances with new ones                    | Large clusters, gradual rollout  |
| **Canary Deployment**  | Route small percentage of traffic to new version first           | Testing with real users          |
| **A/B Testing**        | Run two versions simultaneously for different user groups        | Feature comparison               |
| **Recreate**           | Stop old version, start new version                              | Simple apps, acceptable downtime |
| **Shadow Deployment**  | New version receives copy of traffic but doesn't serve responses | Testing under real load          |

---

## Technology Stack Explained

### 1. Docker - Containerization

**What it does in this project:**
Docker packages our Node.js application into a portable container image. This ensures the app runs identically everywhere - on your laptop, server, or cloud.

**Key concept:** A container is like a lightweight virtual machine that includes the app and all its dependencies.

**Project Usage:**

```dockerfile
# Dockerfile.v1 - Building the Blue (v1) version
FROM node:18-alpine
WORKDIR /app
COPY app_v1.js app.js
EXPOSE 3000
CMD ["node", "app.js"]
```

**Commands used:**

```bash
# Build an image
docker build -t devops-el:v1 -f Dockerfile.v1 .

# List images
docker images

# Run a container
docker run -p 3000:3000 devops-el:v1
```

**In our project:** We build two images:

- `devops-el:v1` - Healthy version (Blue)
- `devops-el:v2` - Buggy version (Green) - intentionally broken to demonstrate rollback

---

### 2. Kubernetes - Container Orchestration

**What it does in this project:**
Kubernetes manages our containers - it decides where they run, ensures they stay running, handles networking, and enables the traffic switching between Blue and Green.

**Key concepts:**

- **Pod**: Smallest deployable unit (runs one or more containers)
- **Deployment**: Manages pod replicas and updates
- **Service**: Exposes pods to network traffic, load balances between them
- **Namespace**: Logical separation of resources

**Project Usage:**

```yaml
# Deployment - Defines how to run our app
apiVersion: apps/v1
kind: Deployment
metadata:
  name: devops-el-blue
  namespace: backend
spec:
  replicas: 1
  selector:
    matchLabels:
      app: devops-el
      color: blue # Label to identify Blue version
  template:
    spec:
      containers:
        - name: devops-el
          image: devops-el:v1
          ports:
            - containerPort: 3000
```

```yaml
# Service - Routes traffic to pods with matching labels
apiVersion: v1
kind: Service
metadata:
  name: devops-el-lb
spec:
  selector:
    app: devops-el
    color: blue # Traffic goes to Blue pods
  ports:
    - port: 80
      targetPort: 3000
```

**The Blue-Green Switch:**

```bash
# Switch traffic from Blue to Green by changing the selector
kubectl patch svc devops-el-lb -n backend \
  -p '{"spec":{"selector":{"color":"green"}}}'

# Switch back to Blue (rollback)
kubectl patch svc devops-el-lb -n backend \
  -p '{"spec":{"selector":{"color":"blue"}}}'
```

**Commands used:**

```bash
# Apply configurations
kubectl apply -f k8s-manifests.yaml

# Check deployments
kubectl get deployments -n backend

# Check pods
kubectl get pods -n backend

# Scale deployment
kubectl scale deployment/devops-el-green --replicas=1 -n backend

# Check service selector
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}'
```

---

### 3. Jenkins - CI/CD Automation

**What it does in this project:**
Jenkins automates the entire deployment pipeline - building images, deploying to Kubernetes, switching traffic, monitoring health, and rolling back if needed. Without Jenkins, you would run each command manually.

**Key concepts:**

- **Pipeline**: A series of automated steps (stages)
- **Agent**: Machine that executes the pipeline
- **Stage**: A logical group of steps
- **Post Actions**: Steps that run after pipeline (success/failure handling)

**Project Usage:**

```groovy
// Jenkinsfile - Defines our CI/CD pipeline
pipeline {
    agent {
        label 'worker-node'    // Run on local machine
    }

    stages {
        stage('Build v2 Image') {
            steps {
                sh '''
                    eval $(minikube docker-env)
                    docker build -t devops-el:v2 -f Dockerfile.v2 .
                '''
            }
        }

        stage('Deploy to Green') {
            steps {
                sh '''
                    kubectl set image deployment/devops-el-green \
                      devops-el=devops-el:v2 -n backend
                    kubectl scale deployment/devops-el-green \
                      --replicas=1 -n backend
                '''
            }
        }

        stage('Switch Traffic to Green') {
            steps {
                sh '''
                    kubectl patch svc devops-el-lb -n backend \
                      -p '{"spec":{"selector":{"color":"green"}}}'
                '''
            }
        }

        stage('Health Monitoring') {
            steps {
                sh '''
                    # Check if API returns 200 OK
                    response=$(curl -s -o /dev/null -w "%{http_code}" \
                      $BACKEND_URL/api/status)
                    if [ "$response" != "200" ]; then
                        exit 1  # Trigger rollback
                    fi
                '''
            }
        }
    }

    post {
        failure {
            // Automatic rollback on any failure
            sh '''
                kubectl patch svc devops-el-lb -n backend \
                  -p '{"spec":{"selector":{"color":"blue"}}}'
            '''
        }
    }
}
```

**Pipeline Flow:**

```
Build Image --> Deploy to Green --> Switch Traffic --> Monitor Health
                                                            |
                                                    [If errors detected]
                                                            |
                                                      ROLLBACK TO BLUE
```

---

### 4. Ansible - Configuration Automation

**What it does in this project:**
Ansible provides an alternative way to automate Kubernetes operations using declarative YAML playbooks. It is idempotent - running the same playbook multiple times produces the same result.

**Key concepts:**

- **Playbook**: YAML file defining automation tasks
- **Task**: A single action to perform
- **Inventory**: List of target machines
- **Idempotent**: Safe to run multiple times

**Project Usage:**

```yaml
# ansible/deploy-green.yaml
---
- name: Blue-Green Deployment - Deploy to Green
  hosts: localhost
  connection: local
  vars:
    namespace: "backend"
    deployment_name: "devops-el-green"
    image_tag: "devops-el:v2"

  tasks:
    - name: Update Green deployment image
      shell: |
        kubectl set image deployment/{{ deployment_name }} \
          devops-el={{ image_tag }} -n {{ namespace }}

    - name: Scale up Green deployment
      shell: |
        kubectl scale deployment/{{ deployment_name }} \
          --replicas=1 -n {{ namespace }}

    - name: Switch traffic to Green
      shell: |
        kubectl patch svc devops-el-lb -n {{ namespace }} \
          -p '{"spec":{"selector":{"color":"green"}}}'
```

**Commands used:**

```bash
# Run the playbook
ansible-playbook ansible/deploy-green.yaml

# Run with custom variables
ansible-playbook ansible/deploy-green.yaml -e "image_tag=devops-el:v3"
```

---

## How Everything Works Together

```
Developer pushes code
        |
        v
+------------------+
|     JENKINS      |  <-- Orchestrates the entire process
+------------------+
        |
        v
+------------------+
|     DOCKER       |  <-- Builds container images (v1, v2)
+------------------+
        |
        v
+------------------+
|   KUBERNETES     |  <-- Runs containers, manages traffic routing
|                  |
|  [Blue Pods]     |  <-- v1 (current live)
|  [Green Pods]    |  <-- v2 (new version)
|  [Service]       |  <-- Routes traffic to Blue OR Green
+------------------+
        |
        v
+------------------+
|     ANSIBLE      |  <-- Alternative automation for K8s tasks
+------------------+
```

---

## Quick Reference Commands

### Docker

```bash
docker build -t IMAGE:TAG -f Dockerfile .   # Build image
docker images                                # List images
docker ps                                    # List running containers
docker logs CONTAINER                        # View container logs
```

### Kubernetes

```bash
kubectl get pods -n NAMESPACE               # List pods
kubectl get svc -n NAMESPACE                # List services
kubectl apply -f FILE.yaml                  # Apply configuration
kubectl scale deployment/NAME --replicas=N  # Scale pods
kubectl logs POD_NAME -n NAMESPACE          # View pod logs
kubectl describe pod POD_NAME -n NAMESPACE  # Pod details
```

### Jenkins

```bash
# Access Jenkins UI
http://YOUR_IP:8080

# View logs
docker logs jenkins
```

### Ansible

```bash
ansible-playbook PLAYBOOK.yaml              # Run playbook
ansible-playbook PLAYBOOK.yaml -e "VAR=val" # Run with variables
ansible --version                           # Check version
```

---

## Summary

| Tool           | Role          | Key Action in Project                         |
| -------------- | ------------- | --------------------------------------------- |
| **Docker**     | Packaging     | Builds app into container images              |
| **Kubernetes** | Running       | Manages containers, switches traffic          |
| **Jenkins**    | Automation    | Orchestrates build, deploy, monitor, rollback |
| **Ansible**    | Configuration | Alternative automation for K8s operations     |

This combination enables automated, zero-downtime deployments with instant rollback capability.
