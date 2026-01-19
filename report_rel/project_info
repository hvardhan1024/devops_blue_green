## 1. Project Description/Summary

### Overview

This project demonstrates a **blue-green deployment** strategy in a DevOps environment, which is a technique for releasing software updates with zero downtime and easy rollback. The core idea is to maintain two identical production environments: "blue" (the current live version) and "green" (the new version). Updates are deployed to the inactive green environment, tested, and then traffic is switched from blue to green. If issues are detected (e.g., via monitoring), traffic instantly rolls back to blue.

The demo application is a simple full-stack web app:

- **Backend**: A Node.js HTTP server exposing APIs (`/`, `/health`, `/api/status`). Version 1 (v1) is healthy; Version 2 (v2) simulates a bug (404 error on `/api/status` to trigger rollback).
- **Frontend**: A one-page Single Page Application (SPA) dashboard built with HTML/CSS/JS, served via Nginx. It polls the backend APIs every 5 seconds to display real-time status (version, health, API query results) in a visual interface with color-coded boxes (green for healthy, red for errors).
- **Deployment Flow**: The system starts on blue (v1). A new version (v2) is built and deployed to green. Traffic switches seamlessly. Monitoring detects the bug and auto-rolls back to blue, scaling down green to save resources.
- **Key Features**:
  - Zero-downtime traffic switch using Kubernetes selectors.
  - Automated monitoring (3 checks over 30 seconds) with threshold-based rollback.
  - Visual demo via frontend dashboard, showing live updates without page reloads.
  - Designed for a single laptop (no VMs/cloud) for portability and low cost.

### Objectives

- Showcase DevOps principles: Automation, CI/CD, resilience, and monitoring.
- Prove zero-downtime updates in a containerized, orchestrated environment.
- Simulate real-world failure (bug in v2) and auto-recovery.
- Total Setup Time: 2-3 hours; Demo Run Time: 5-10 minutes per cycle.

### Scope and Assumptions

- Local development/demo environment (e.g., Minikube for Kubernetes).
- Assumes basic knowledge of terminal commands; scalable to cloud (e.g., EKS/GKE).
- Limitations: Single-node cluster (no high availability); placeholder tests (expandable).

### Benefits Demonstrated

- Reduced risk: Rollback in seconds without user impact.
- Efficiency: Automated builds, deploys, and monitoring.
- Visual Engagement: Frontend makes the demo interactive and easy to understand.

This project aligns with modern DevOps practices, making it ideal for educational, interview, or portfolio purposes.

---

## 2. Tools Used and Their Purposes

The project leverages a minimal set of open-source tools for containerization, orchestration, automation, and monitoring. Below is a table summarizing each tool, its role, and why it was chosen.

| Tool                          | Purpose in the Project                                                                                                                                                                                  | Why Chosen?                                                                                                                                     |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| **Docker**                    | Containerizes the backend (Node.js app) and frontend (Nginx SPA) into portable images (e.g., `myapp:v1`, `frontend:v1`). Ensures consistent environments across blue/green.                             | Lightweight and standard for building/running apps in isolated containers. Handles dependencies without polluting the host system.              |
| **Kubernetes (via Minikube)** | Orchestrates deployments, services, and namespaces for blue/green environments. Manages pods, scaling, and traffic routing (e.g., patching Service selectors for switches).                             | Provides robust container orchestration with built-in load balancing and rollback features. Minikube enables local testing without cloud costs. |
| **Jenkins**                   | Automates the CI/CD pipeline: Pulls code from GitHub (optional), builds Docker images, pushes to Docker Hub (optional), deploys to green, switches traffic, monitors health, and rolls back on failure. | Open-source CI/CD tool for scripting workflows. Handles manual approvals and integrates with other tools like Ansible.                          |
| **Ansible**                   | Automates Kubernetes configurations (e.g., updating image tags, scaling deployments) in a declarative way. Used in playbooks for deploy/scale/rollback tasks.                                           | Idempotent automation for infrastructure as code. Simplifies repetitive K8s tasks without raw kubectl scripts.                                  |
| **Node.js**                   | Powers the backend server with API endpoints for health checks and status queries. Simulates versions (v1 healthy, v2 buggy).                                                                           | Simple, lightweight JavaScript runtime for web servers. Easy to containerize and debug.                                                         |
| **Nginx**                     | Serves the static frontend SPA (HTML/CSS/JS dashboard). Handles HTTP requests for the visual interface.                                                                                                 | High-performance web server for static content. Minimal overhead and easy Docker integration.                                                   |
| **curl (Built-in)**           | Used in monitoring scripts/stages to probe API endpoints (e.g., check `/api/status` for 200 OK).                                                                                                        | Basic command-line tool for HTTP requests. No extra installation needed for health checks.                                                      |
| **GitHub (Optional)**         | Hosts the source code for version control and CI triggers.                                                                                                                                              | Standard for code repo; enables automated pulls in Jenkins.                                                                                     |
| **Docker Hub (Optional)**     | Registry for storing and pulling built images.                                                                                                                                                          | Free public repo for image sharing; integrates with Docker builds.                                                                              |

These tools form a cohesive stack: Docker for packaging, Kubernetes for running, Jenkins/Ansible for automating, and built-ins for monitoring.

---

## 3. Execution Steps

This section provides a detailed, sequential guide to set up, run, and demo the project. It's divided into phases for ease. Run commands in a terminal from a dedicated folder (e.g., `blue-green-demo`). Assumes macOS/Linux; adjust for Windows.

### Phase 1: Environment Setup (20-30 mins)

1. Install Docker: `docker --version` (if missing: `brew install --cask docker` on macOS or `sudo apt install docker.io` on Linux). Start Docker Desktop.
2. Install Minikube & kubectl: `brew install minikube kubectl`. Start: `minikube start --driver=docker --cpus=2 --memory=4g`.
3. Install Ansible: `pip install ansible kubernetes.core`.
4. Start Jenkins: `docker run -d -p 8080:8080 -p 50000:50000 -v $(pwd)/jenkins_home:/var/jenkins_home -v $(pwd):/workspace --name jenkins jenkins/jenkins:lts`. Unlock via `docker logs jenkins`, install plugins (Ansible, Docker Pipeline, Kubernetes), create admin user.
5. Set up Jenkins Agent (if using): Use your `docker run` command for `jenkins-agent-1`, configure node in Jenkins UI as "worker-node".

### Phase 2: Build Application Components (30 mins)

1. Backend (Node.js):
   - Create `app.js`, `Dockerfile`, `package.json` (as per earlier code; include no-cache headers).
   - Build: `docker build -t myapp:v1 .`.
2. Frontend (Nginx SPA):
   - Create `frontend/` with `index.html` (polling JS with cache-buster), `nginx.conf` (no-cache), `Dockerfile`.
   - Build: `cd frontend && docker build -t frontend:v1 . && cd ..`.
3. Update `index.html` with backend URL (from later Minikube service).

### Phase 3: Configure Kubernetes (30 mins)

1. Create namespaces: `kubectl create ns blue green`.
2. Create/apply `k8s-manifests.yaml` (Deployments/Services for backend/frontend in blue/green).
3. Expose: Get URLs via `minikube service myapp-lb --url` and `frontend-lb --url`.
4. Test initial blue: Browser to frontend URL shows v1 healthy.

### Phase 4: Set Up Automation (45-60 mins)

1. Create Ansible playbooks: `inventory.ini`, `deploy-green.yml` (with docker pull), `deploy-frontend-green.yml`, `scale-down-green.yml`, `monitor.yml`.
2. Jenkins Pipeline: Create job "blue-green-pipeline", paste Groovy script (targets agent, builds v2 buggy, deploys, switches, monitors, rolls back).
3. Optional: Integrate GitHub for code pulls.

### Phase 5: Run the Demo (10 mins)

1. Start: Frontend shows blue v1.
2. Trigger Jenkins: Build Now → Prep v2 (buggy build), test, deploy to green.
3. Approve switch: Traffic to green → Frontend shows v2 with red error.
4. Monitor: Detects 404s → Auto-rolls back to blue, scales down green.
5. Verify: No downtime; frontend auto-updates to healthy.

### Phase 6: Cleanup and Reset

1. `minikube stop; docker stop jenkins; kubectl delete -f k8s-manifests.yaml`.
2. Reset for re-demo: Re-apply manifests.

### Potential Issues & Troubleshooting

- Caching: Fixed with headers (as discussed).
- Errors: Check logs (`kubectl logs`, Jenkins console, `docker logs`).
- Scaling: Adjust replicas/CPUs if laptop lags.

This completes the execution. For a full demo video/script, let me know!
