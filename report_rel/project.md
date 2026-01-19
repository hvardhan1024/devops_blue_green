# Table of Contents

1. [Introduction](#1-introduction)
   - [Background and Motivation](#background-and-motivation)
   - [Overview of DevOps Culture and Practices](#overview-of-devops-culture-and-practices)
   - [Problem Statement](#problem-statement)
   - [Objectives of the Project](#objectives-of-the-project)
   - [Scope of the Project](#scope-of-the-project)
2. [Literature Survey / Related Work](#2-literature-survey--related-work)
   - [Evolution of DevOps Tools and Practices](#evolution-of-devops-tools-and-practices)
   - [Containerization with Docker – Prior Studies](#containerization-with-docker--prior-studies)
   - [Container Orchestration using Kubernetes](#container-orchestration-using-kubernetes)
   - [Infrastructure Automation using Ansible](#infrastructure-automation-using-ansible)
   - [Gaps Identified in Existing Systems](#gaps-identified-in-existing-systems)
3. [System Architecture Overview](#3-system-architecture-overview)
   - [High-Level System Architecture Diagram](#high-level-system-architecture-diagram)
   - [DevOps Toolchain Architecture](#devops-toolchain-architecture)
   - [CI/CD Pipeline Overview](#cicd-pipeline-overview)
   - [Interaction Between Docker, Kubernetes, and Ansible](#interaction-between-docker-kubernetes-and-ansible)
   - [Deployment Environment Description](#deployment-environment-description)
4. [Technology Stack](#4-technology-stack)
   - [Operating System](#operating-system)
   - [Version Control System (Git/GitHub/GitLab)](#version-control-system-gitgithubgitlab)
   - [Containerization Tool – Docker](#containerization-tool--docker)
   - [Container Orchestration Platform – Kubernetes](#container-orchestration-platform--kubernetes)
   - [Configuration Management Tool – Ansible](#configuration-management-tool--ansible)
   - [CI/CD Tools (Jenkins / GitHub Actions / GitLab CI)](#cicd-tools-jenkins--github-actions--gitlab-ci)
   - [Monitoring and Logging Tools (Optional)](#monitoring-and-logging-tools-optional)
5. [Implementation Details](#5-implementation-details)
   - [5.1 Application Setup](#51-application-setup)
   - [5.2 Docker Implementation](#52-docker-implementation)
   - [5.3 Kubernetes Implementation](#53-kubernetes-implementation)
   - [5.4 Ansible Automation](#54-ansible-automation)
6. [CI/CD Pipeline Design](#7-cicd-pipeline-design)
   - [Continuous Integration Workflow](#continuous-integration-workflow)
   - [Automated Testing (Optional)](#automated-testing-optional)
   - [Continuous Deployment Strategy](#continuous-deployment-strategy)
   - [Pipeline Configuration Files](#pipeline-configuration-files)
   - [End-to-End Deployment Flow](#end-to-end-deployment-flow)
7. [Results and Screenshots](#8-results-and-screenshots)
8. [Advantages and Limitations](#9-advantages-and-limitations)
9. [Conclusion](#10-conclusion)
10. [References](#references)

## 1. Introduction

### Background and Motivation

Modern software systems are frequently updated to address defects, security requirements, and evolving user needs. In such environments, downtime during deployments directly affects reliability and user experience. Blue-green deployment is a practical release strategy designed to reduce deployment risk by maintaining two production-grade environments. One environment (blue) serves live traffic, while a second environment (green) hosts the candidate release. After validation, traffic is switched from blue to green. If faults are detected, traffic can be reverted quickly.

This project implements a blue-green deployment workflow using containerization (Docker), orchestration (Kubernetes), configuration automation (Ansible), and CI/CD coordination (Jenkins). The implementation is designed as an educational DevOps system that demonstrates repeatable deployments, controlled traffic switching, and monitoring-driven rollback.

In conventional “in-place” deployments, the live environment is modified directly during an upgrade. Although simple, this approach introduces risk because the system is partially changed while still serving users. Rollback often becomes difficult because it may require reapplying older binaries, restoring prior configuration, or restarting services in a controlled order. Blue-green deployment reduces this operational complexity by keeping the new version isolated until it is ready for exposure.

The motivation for choosing Kubernetes as the orchestration layer is that Kubernetes provides clear and inspectable primitives for rollout and traffic routing. By expressing blue and green environments as separate deployments and directing traffic through a stable service, the release decision becomes an explicit configuration change that can be audited, scripted, and reversed.

The motivation for including a monitoring-driven rollback mechanism is that a deployment being “successful” at the infrastructure level does not guarantee correctness at the application level. Therefore, the project validates a functional endpoint repeatedly after the switch and uses a threshold policy to decide whether the new release should remain active.

### Overview of DevOps Culture and Practices

DevOps is a set of practices that integrates software development and IT operations to improve delivery frequency, reliability, and maintainability. Core principles include automation of build and deployment processes, infrastructure as code, continuous feedback from monitoring, and reproducible environments. Containerization and orchestration align naturally with DevOps goals because they promote consistent runtime behavior and enable controlled release mechanisms.

The implemented workflow reflects common DevOps practices: source-controlled configuration, automated image builds, environment parity through containers, and operational validation using health and status checks.

From an academic perspective, DevOps is not only tool usage but also a process discipline. The project demonstrates this discipline through:

- **Automation of routine steps** (build, deploy, switch) so that the release procedure is repeatable.
- **Immutable artifacts** (Docker images) so that the deployed runtime does not depend on local environment state.
- **Separation of concerns** between building artifacts (CI) and activating releases (CD).
- **Continuous feedback** through monitoring checks that verify both availability and functional behavior.

Although the application itself is deliberately simple, the operational workflow mirrors real deployment pipelines used for larger services. This makes the system suitable for laboratory demonstration and faculty evaluation.

### Problem Statement

Traditional deployment approaches often introduce service interruptions or require manual intervention during releases. In many academic and small-scale setups, deployment is performed directly on the running system, which increases the risk of downtime and complicates rollback. The absence of an automated switching and rollback mechanism further increases operational risk.

The problem addressed is the design and implementation of a deployment pipeline that enables near-zero downtime releases with a deterministic rollback mechanism based on post-deployment validation.

In addition, the pipeline must ensure that:

1. The user-facing endpoint remains stable during upgrades.
2. The inactive environment can be prepared without affecting current users.
3. The switch can be executed quickly and reverted immediately if faults appear.
4. The rollback decision is based on observed failure signals (HTTP status codes) rather than manual judgement.

These requirements are satisfied by routing traffic through a Kubernetes service selector, deploying the candidate version to a separate deployment (green), and using scripted health/functional checks to make the accept-or-rollback decision.

### Objectives of the Project

The objectives of the project are to implement a complete blue-green deployment workflow for a containerized web application and to demonstrate the workflow through reproducible artifacts and observable runtime behavior. This includes containerizing a backend and frontend, orchestrating deployments using Kubernetes, automating green deployment activation and traffic switching using Ansible, building and publishing images using a CI pipeline in Jenkins, and validating releases using a monitoring script that can automatically rollback on repeated failures.

### Scope of the Project

The scope includes a minimal full-stack application, a Kubernetes-based blue-green deployment model, and automation scripts for deployment and monitoring. The project is structured for local or lab environments (for example, using Minikube or a comparable Kubernetes setup) and can be extended to cloud-managed Kubernetes platforms.

The report focuses on deployment strategy, tooling integration, and operational workflow rather than feature-rich application development. High availability across multiple nodes is not the primary goal; instead, the emphasis is on correctness of the blue-green switching logic, automation, and validation.

The project is intended to be executable in a local or laboratory environment, making it feasible to evaluate without cloud infrastructure. The design can be extended to production environments by introducing cluster provisioning automation, readiness/liveness probes, resource constraints, and more comprehensive testing and observability.

## 2. Literature Survey / Related Work

### Evolution of DevOps Tools and Practices

DevOps practices emerged to address slow release cycles and operational instability. Early automation focused on scripting deployments and configuration. Over time, CI/CD systems matured to provide pipeline-as-code, artifact management, and policy-driven gates. Contemporary DevOps workflows commonly employ containers, orchestration platforms, and infrastructure automation tools to reduce configuration drift and increase repeatability.

Blue-green and canary deployments are widely used strategies for reducing risk during releases. Blue-green emphasizes environment parity and fast rollback through traffic switching, while canary releases gradually shift traffic to a new version. The blue-green strategy is well suited for environments where deterministic switching is preferred over gradual exposure.

The evolution of DevOps tooling can be viewed as a movement from manual operations to repeatable, auditable automation. Early deployments were frequently executed through checklists and direct server access, which made releases sensitive to human error and hard to reproduce. Configuration management tools introduced the idea of a desired state and idempotent convergence, reducing drift between environments. CI systems later strengthened this workflow by producing build artifacts on every change, enabling faster feedback cycles.

As delivery frequency increased, release strategies became critical for maintaining reliability. Blue-green deployment fits environments where a clear separation is required between the “currently live” version and the “candidate” version. In contrast, canary releases trade determinism for gradual exposure and require traffic splitting and monitoring at a finer granularity. For educational environments, blue-green is often preferred because it can be demonstrated with fewer infrastructure components while still achieving strong rollback capabilities.

### Containerization with Docker – Prior Studies

Containerization provides application portability by packaging runtime dependencies and application code into immutable images. Docker has become a standard tool for creating and distributing container images. Prior studies and industrial practice report reductions in environment inconsistency issues when containerization is used for development-to-production parity. Docker also supports layered images, enabling efficient rebuilds and versioned releases.

In this project, Docker enables consistent execution of both backend and frontend components, ensuring that blue and green environments differ only by image version and configuration.

From a CI/CD perspective, Docker images create a strict artifact boundary between build and deployment. The pipeline builds an image once and deploys that exact image across environments. This practice reduces the risk of environment-specific behavior and enables reproducible demonstrations, which is especially important for academic evaluation where the system may be run on different machines.

Containerization also requires careful handling of cache behavior at the application level. If client-side caching is not controlled, switching traffic may not be reflected correctly in a dashboard view. Therefore, many practical demonstrations include explicit cache-control headers in API responses so that the observed system state reflects the active deployment rather than cached responses.

### Container Orchestration using Kubernetes

Kubernetes provides primitives such as deployments, services, labels/selectors, and namespaces to manage containerized applications at scale. Deployments support declarative desired state and controlled scaling. Services provide stable networking and load balancing across pods. Label-based selection enables flexible traffic routing without changing application code.

Blue-green deployment in Kubernetes is commonly implemented by maintaining separate deployments for blue and green and switching traffic by updating service selectors, ingress rules, or service mesh routing. This project uses service selector switching, which is conceptually simple and well suited for academic demonstration.

Kubernetes provides a clean separation between “how the system should look” (desired state) and “what is currently running” (observed state). Controllers reconcile the cluster continuously to match the desired state. Services provide stable identities for networking, and label selectors determine which pods receive traffic. Because selectors are explicit and inspectable, they serve as a strong foundation for blue-green switching.

Selector-based routing is particularly appropriate for classroom demonstrations because it does not require a service mesh or advanced traffic management layer. It also makes rollback a single configuration change, reducing recovery time and simplifying verification.

### Infrastructure Automation using Ansible

Ansible is a configuration management and automation tool based on declarative playbooks and idempotent execution. It is often used to provision software dependencies, configure systems, and perform repeatable application deployments. The Kubernetes collection for Ansible provides modules that interact with the Kubernetes API for applying manifests, scaling resources, and patching configurations.

This project uses Ansible to update the green deployment image, scale green replicas, and patch the service selector to perform traffic switching.

Ansible playbooks are well suited for orchestrating ordered operational actions. While Kubernetes manifests can define the steady-state configuration, the blue-green workflow requires a release procedure: update green, scale green, switch traffic, validate, and potentially rollback. Ansible provides a structured, parameterized way to express this procedure and to reuse it across multiple release cycles.

In practice, Ansible and CI tools are often combined. CI tools build and publish artifacts, while Ansible performs environment activation using those artifacts. This separation supports clearer operational responsibilities and reduces coupling between build logic and deployment logic.

### Gaps Identified in Existing Systems

In many small-scale deployments, release processes remain manual and error-prone. Common gaps include a lack of environment parity, missing automated rollback, and insufficient post-deployment validation. For educational projects, deployments may focus on functionality rather than operational reliability.

This implementation addresses these gaps by integrating containerization, orchestration, automation, and monitoring checks into a coherent blue-green workflow.

A key contribution in this context is the explicit definition of acceptance criteria. Rather than relying only on “deployment succeeded,” the system validates a functional endpoint and uses a small time window of repeated checks to reduce false positives. This aligns with operational reliability practices where releases are considered complete only after a post-deployment verification period.

## 3. System Architecture Overview

### High-Level System Architecture Diagram

Figure 1 presents the high-level architecture of the system. The frontend is served as a static dashboard from an Nginx container, while the backend is a Node.js HTTP server container exposing health and status endpoints. Kubernetes services provide stable access and route traffic to either the blue or green deployment using label selectors.

**Figure 1: High-Level System Architecture (Blue-Green Deployment)**

```mermaid
flowchart LR
  subgraph K8S[Kubernetes Cluster]
    subgraph NSB[Namespace: backend]
      SVCB[Service: devops-el-lb]
      DB[Deployment: devops-el-blue]
      DG[Deployment: devops-el-green]
      PB[(Pods: blue)]
      PG[(Pods: green)]
      DB --> PB
      DG --> PG
      SVCB --> PB
    end

    subgraph NSF[Namespace: frontend]
      SVCF[Service: frontend-lb]
      FB[Deployment: frontend-blue]
      FG[Deployment: frontend-green]
      PFB[(Pods: blue)]
      PFG[(Pods: green)]
      FB --> PFB
      FG --> PFG
      SVCF --> PFB
    end
  end

  U[User Browser] --> SVCF
  SVCF --> U
  U --> SVCB
```

The traffic switching mechanism is implemented by changing the backend service selector from blue to green (or vice versa). The green deployment is initially scaled to zero replicas, conserving resources until a release is initiated.

In Kubernetes terms, the blue and green environments are represented as separate `Deployment` objects that share a common application label (e.g., `app: devops-el`) and differ by a color label (e.g., `color: blue` vs `color: green`). The backend `Service` selects pods using these labels. As a result, the service name and port remain stable, while the pods behind the service can be switched by changing only the selector value.

This design has two practical advantages. First, it avoids changing DNS names or URLs during a switch, which reduces complexity for clients and for evaluation. Second, it supports fast rollback because selector changes are lightweight compared to rebuilding or redeploying the entire application.

The frontend is deployed in a similar blue-green pattern primarily for symmetry and completeness of the system architecture. In the present workflow, the backend switch and rollback are the critical elements because the monitoring signals are derived from backend endpoints.

### DevOps Toolchain Architecture

The DevOps toolchain consists of a CI system (Jenkins), container build tooling (Docker), a container registry (Docker Hub or local registry), and a deployment automation tool (Ansible) that interacts with the Kubernetes API. This arrangement separates concerns: the pipeline produces versioned images, and deployment automation ensures consistent rollout and switching logic.

In an academic DevOps pipeline, this separation is important for clarity. The CI component is responsible for producing artifacts in a repeatable way, while the CD/automation layer is responsible for applying those artifacts to an environment and controlling release procedures. By keeping these steps distinct, it becomes easier to demonstrate and explain the pipeline stages, and it reduces the chance that deployment behavior depends on the local state of a developer machine.

The registry plays the role of an artifact store. Even when images are built locally for a demonstration, the conceptual model remains the same: a versioned image is the unit of deployment. This is aligned with best practices where deployments consume immutable artifacts rather than rebuilding from source in the target environment.

**Figure 2: DevOps Toolchain Architecture**

```mermaid
flowchart LR
  DEV[Developer Commit] --> SCM[Git Repository]
  SCM --> JENK[Jenkins Pipeline]
  JENK --> DKR[Docker Build]
  DKR --> REG[Container Registry]
  JENK --> ANS[Ansible Playbook]
  ANS --> K8S[Kubernetes API]
  K8S --> RUN[Blue/Green Deployments]
```

### CI/CD Pipeline Overview

The pipeline follows an artifact-first approach. The CI stage builds a Docker image from version-controlled source code and tags the image (for example, using the Git commit hash). The image is then pushed to a registry so that deployments can pull immutable artifacts.

The CD stage deploys the new image into the green environment, scales the green deployment, and switches traffic by patching the Kubernetes service selector. Post-deployment monitoring validates the release; if validation fails, the service selector is reverted to blue and green is scaled down.

This workflow embodies a common “deploy, switch, observe” sequence. Green is first made ready (deployment updated and scaled), traffic is switched, and then monitoring verifies whether the new version meets acceptance criteria. The observation period is essential for correctness because many failures are not visible at deployment time; they become apparent only when real requests hit the service.

The rollback action is intentionally designed to be minimal and deterministic. By patching the service selector back to blue and scaling down green, the system both restores the stable version and reclaims resources used by the candidate version. This is particularly beneficial for local clusters where resources are limited.

### Interaction Between Docker, Kubernetes, and Ansible

Docker packages the backend and frontend into immutable images, ensuring that runtime dependencies do not vary across environments. Kubernetes runs those images as pods and exposes them through services. Ansible provides repeatable operational actions over Kubernetes resources such as updating deployment images, scaling deployments, and modifying service selectors.

The switching logic is driven by Kubernetes labels (for example, `color: blue` and `color: green`), making the blue-green separation explicit and observable via Kubernetes queries.

Operationally, Docker and Kubernetes provide complementary guarantees. Docker provides consistent packaging (the same filesystem and runtime dependencies), while Kubernetes provides consistent execution (pods, scaling, and service routing). Ansible then provides controlled automation over Kubernetes state transitions, which is useful when an ordered sequence is required.

The interaction can be summarized as follows: Docker produces the artifact, Kubernetes runs the artifact in two parallel environments, and Ansible performs the controlled transition from “blue live” to “green live” by updating deployment state and service routing.

### Deployment Environment Description

The Kubernetes manifests define separate namespaces for backend and frontend components. Within each namespace, two deployments represent blue and green environments. The services are created as type `LoadBalancer` to expose endpoints in environments such as Minikube, where `minikube service ... --url` provides reachable service URLs.

Using a LoadBalancer service type in local clusters is primarily a convenience for demonstrations because it provides a consistent access mechanism without requiring ingress configuration. Alternative exposure methods include NodePort services, port-forwarding, or ingress controllers. Each method has trade-offs. NodePort is simple but exposes a fixed port on the node, port-forwarding is useful for debugging but not ideal for continuous access, and ingress controllers provide production-like routing but introduce additional components.

For evaluation, it is important to confirm that service endpoints are reachable and that switching does not change the endpoint itself. This can be done by retrieving the service URL once and repeatedly invoking the endpoints before and after switching. The constant endpoint with changing responses provides direct evidence of blue-green routing.

The system includes a monitoring script that performs periodic HTTP checks against a backend endpoint and triggers rollback actions via `kubectl` if the error threshold is exceeded.

The monitoring design intentionally uses a functional endpoint (`/api/status`) rather than only a health endpoint. A health endpoint may return success even when business logic is broken. In contrast, a functional endpoint represents the ability of the service to respond correctly to a real request. In this project, the status endpoint is used as a simplified but effective proxy for correctness.

The rollback trigger is threshold-based. Instead of rolling back on the first failure, the script counts failures across multiple checks. This reduces the sensitivity to transient errors and models a basic operational practice where sustained failure indicates a release defect.

## 4. Technology Stack

### Operating System

The implementation is compatible with Linux-based development environments. The automation scripts and toolchain assume standard POSIX shell behavior and common CLI tools.

Linux is widely adopted for DevOps workflows due to its native support for container runtimes, scripting, and developer tooling. The monitoring script in this project is implemented as a Bash script and uses standard tools (`curl`, `kubectl`), which are readily available or easily installable on Linux distributions.

For a reproducible evaluation, it is recommended to document the specific environment configuration (Docker version, Kubernetes distribution/version, and Ansible collection versions). Even when the project is executed locally, explicitly stating these versions improves the academic quality of the submission by making execution assumptions clear.

### Version Control System (Git/GitHub/GitLab)

Source code and configuration files are intended to be version-controlled using Git. A Git-based workflow enables traceability, controlled releases, and CI triggers based on commits.

The value of version control is not limited to application code. In DevOps, pipeline definitions, Kubernetes manifests, and automation playbooks are also treated as source-controlled assets. This enables reproducibility and allows evaluators to inspect the exact configuration that produced the observed deployment behavior.

In a CI pipeline, Git metadata can be used to tag images (e.g., a short commit hash), providing an auditable link between a running deployment and the exact source revision.

### Containerization Tool – Docker

Docker is used to build container images for the backend and frontend components. The backend image is based on `node:18-alpine` and exposes port 3000. The frontend image is based on `nginx:alpine` and serves a static `index.html` dashboard over port 80.

Docker enables the project to package the runtime dependencies in a consistent manner. For the backend, using a Node.js base image avoids host-level dependency installation and ensures that the application runs similarly across machines. For the frontend, Nginx provides a simple, reliable static server suitable for a dashboard-based demonstration.

The project intentionally uses minimal Dockerfiles to keep the build process transparent. This aligns with academic reporting requirements where the focus is on the DevOps workflow rather than complex build systems.

### Container Orchestration Platform – Kubernetes

Kubernetes orchestrates application execution via deployments and services. Blue and green deployments are distinguished with labels and are switched by updating the service selector. The green deployments are initially scaled to zero replicas and are activated only during release operations.

The Kubernetes deployment model supports replica management, restart behavior, and declarative configuration. These features allow the system to represent the blue and green environments explicitly and to manage resource usage by scaling the inactive environment down.

The service abstraction is central to the design. Clients communicate with a stable service identity, and the system controls the active version by modifying selector rules. This makes the switching mechanism both technically correct and easy to explain during evaluation.

### Configuration Management Tool – Ansible

Ansible automates deployment tasks using playbooks executed locally. The playbook uses `kubernetes.core` modules to update the image of the green deployment, scale it, and patch the service selector to switch traffic.

The `kubernetes.core` modules provide a structured interface to Kubernetes resources. This is preferable to ad-hoc scripting because it allows the playbook to express resource definitions directly and to be extended with checks, retries, and variable-driven configuration.

Because the playbook runs locally, it demonstrates a common DevOps pattern: the automation controller interacts with the Kubernetes API using kubeconfig credentials. This avoids the need for remote SSH access to cluster nodes, which may not be available in managed clusters.

### CI/CD Tools (Jenkins / GitHub Actions / GitLab CI)

Jenkins is used as the CI coordinator. The pipeline pulls source code from a Git repository, builds a Docker image, tags it (for example, using the commit hash), and pushes it to a container registry. The CI pipeline can be extended to trigger deployment automation via Ansible as part of continuous delivery.

Jenkins provides explicit stage separation and detailed logs that are useful for academic documentation. In many university environments, Jenkins can be run locally using a container, allowing the demonstration to be performed without external services.

While GitHub Actions or GitLab CI could also implement similar workflows, Jenkins is a suitable choice when a standalone CI server is required and when pipeline configuration must be demonstrated directly through a Jenkinsfile.

### Monitoring and Logging Tools (Optional)

Monitoring is implemented using HTTP probes executed by a shell script. The script performs repeated checks against a backend API endpoint and uses threshold-based logic to initiate rollback actions. Kubernetes logs are available through `kubectl logs` for backend and frontend pods.

The monitoring approach focuses on correctness signals (HTTP status codes) rather than infrastructure metrics. This aligns with the project objective of demonstrating release validation and rollback logic. Kubernetes logging is used as a supporting tool for troubleshooting, allowing the evaluator to correlate observed failures with backend responses.

For extended work, the same validation logic can be enhanced using metrics collection and dashboards. However, the current implementation remains deliberately lightweight to keep the core blue-green mechanism clear.

A compact summary of the stack is shown in Table 1.

**Table 1: Technology Stack Summary**

| Layer            | Tool/Component      | Role in the System                                            |
| ---------------- | ------------------- | ------------------------------------------------------------- |
| Application      | Node.js HTTP server | Provides endpoints `/`, `/health`, `/api/status`              |
| Frontend         | Nginx static server | Hosts a dashboard that polls backend APIs                     |
| Containerization | Docker              | Builds immutable images for backend and frontend              |
| Orchestration    | Kubernetes          | Runs blue/green deployments and routes traffic via services   |
| Automation       | Ansible             | Updates images, scales deployments, patches service selectors |
| CI               | Jenkins             | Automates build and push of container images                  |
| Validation       | curl + shell script | Performs post-deployment checks and triggers rollback         |

## 5. Implementation Details

### 5.1 Application Setup

#### Application Description (Microservice / Web App)

The backend application is a lightweight Node.js HTTP server implemented in a single file. It listens on port 3000 and exposes three primary endpoints. The root endpoint (`/`) returns a versioned response message. The health endpoint (`/health`) returns a simple status string intended for readiness/health validation. The status endpoint (`/api/status`) provides an application-level API response and is used by monitoring and the frontend dashboard to validate functional correctness.

The backend sets HTTP headers to disable caching and enables CORS to allow the frontend to query the API endpoints from a browser context.

The endpoint design supports two levels of validation:

- **Availability validation** through `/health`, which indicates that the process is running and responding.
- **Functional validation** through `/api/status`, which indicates that the service can handle a representative request successfully.

The following commands illustrate how the endpoints are validated during demonstration, where the backend service URL is obtained from the Kubernetes service:

```bash
BACKEND_URL=$(minikube service devops-el-lb --url -n backend)
curl -s "$BACKEND_URL/"
curl -s "$BACKEND_URL/health"
curl -i "$BACKEND_URL/api/status"
```

The expected observation is that `/health` returns HTTP 200 and a version-indicating message, while `/api/status` returns HTTP 200 when the active version is correct. If a buggy version is deployed, `/api/status` is the endpoint used to detect the fault and trigger rollback.

The frontend is a static single-page dashboard served by Nginx. It polls backend endpoints periodically (for example, every 5 seconds), displays the observed state, and highlights failures through status presentation. This provides a visible validation surface during blue-green switching and rollback demonstrations.

The dashboard is intentionally simple but operationally meaningful. It acts as a client that continuously issues requests, mimicking user traffic in a controlled way. This helps demonstrate that switching affects real requests in real time. The dashboard distinguishes between blue and green by checking the response content from `/` and then renders the status of `/health` and `/api/status` with clear success/failure indicators.

It is important to note that the dashboard contains an environment-specific backend URL in the current implementation. In a production-style setup, this would be externalized (e.g., using an ingress, a config file, or runtime substitution). For the purpose of this academic project, a fixed URL is sufficient to demonstrate the switching behavior.

#### Source Code Repository Structure

The repository contains backend source code, container build definitions, Kubernetes manifests, an Ansible playbook for deployment, and a monitoring script. The implementation separates frontend and backend builds and deploys them in independent namespaces.

The high-level repository structure is shown below, demonstrating the separation of application logic, containerization, orchestration, and automation:

```text
devops-el/
  app.js
  Dockerfile
  Jenkinsfile
  k8s-manifests.yaml
  monitor.sh
  ansible/
    inventory.ini
    deploy-green.yaml
  frontend/
    Dockerfile
    index.html
```

This structure supports a layered DevOps implementation. The Kubernetes manifests define the desired runtime topology (blue/green deployments and services). The Ansible playbook performs ordered release actions. The monitoring script evaluates the release and initiates rollback if required. Jenkins automates artifact creation and publication.

The role of each major file is summarized below in narrative form:

The backend source file (`app.js`) implements the API endpoints used for both health validation and functional validation. The backend Dockerfile packages this application into a runtime container and defines the network port used by Kubernetes.

The Kubernetes manifest file (`k8s-manifests.yaml`) defines the cluster topology required for blue-green: two deployments for backend (blue and green), a backend service that routes based on the color label, two deployments for frontend, and a frontend service.

The Ansible inventory and playbook (`ansible/inventory.ini`, `ansible/deploy-green.yaml`) express the release procedure for green activation and traffic switching. The playbook parameterizes the image tag and performs ordered steps such as pulling the image, updating the deployment, scaling it, and patching the service selector.

The monitoring script (`monitor.sh`) implements a post-switch verification window. It performs repeated HTTP requests to `/api/status` and triggers rollback if failures exceed the threshold. This script is a simplified model of automated remediation.

The Jenkinsfile (`Jenkinsfile`) defines the CI workflow for building and pushing the Docker image. In a full continuous delivery implementation, it can be extended to invoke the Ansible playbook and monitoring script to execute the complete release lifecycle from a single pipeline.

### 5.2 Docker Implementation

#### Docker Architecture Overview

Docker images are built for both backend and frontend. Each image is designed to be minimal and deterministic. The backend image includes only the application file and a Node.js runtime, while the frontend image contains the static dashboard served by Nginx.

The backend image follows a “single-file application” design to reduce complexity. The Docker build context includes only the `app.js` file, which ensures that the image contents remain small and that the build is deterministic. The frontend image includes only the static `index.html`, which is sufficient for an Nginx-based static dashboard.

From a container security standpoint, minimal images reduce the number of packages and libraries included, which reduces the attack surface. While this project is not a security-focused implementation, the selection of Alpine-based base images and the avoidance of unnecessary dependencies are consistent with basic secure container practices.

Another important operational practice is to treat images as immutable. Once built and tagged, the same tag should refer to the same image content. This principle ensures that a deployment is reproducible and that rollback to a tag is meaningful. In registry workflows, this is enforced by tagging policies and by avoiding “mutable” tags such as `latest` for production routing.

For a quick local verification before Kubernetes deployment, the containers can be run directly:

```bash
docker run --rm -p 3000:3000 devops-el:v1
curl -s http://localhost:3000/health
```

This verification step is useful during development because it isolates application correctness from cluster configuration.

#### Dockerfile Design

The backend Dockerfile uses an Alpine-based Node.js image and runs the application as the container command. The frontend Dockerfile uses an Alpine-based Nginx image and copies the static `index.html` into the default web root. Both images expose only required ports.

A minimal excerpt illustrating the backend runtime entrypoint is shown below.

```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY app.js .
EXPOSE 3000
CMD ["node", "app.js"]
```

The frontend image uses Nginx to host the dashboard. The following design choices support a stable demonstration:

- The container exposes port 80, which is mapped by the Kubernetes service.
- The image contains only static content, reducing the risk of runtime build issues.

In a typical production pipeline, the frontend may be built using a separate build stage (multi-stage Docker build). However, for this project’s dashboard, a single-stage image is sufficient.

#### Image Versioning and Tagging Strategy

A practical tagging approach is to tag images by source revision (for example, a short Git commit hash) to ensure traceability. Blue can reference a stable tag while green receives the candidate tag. This enables deterministic rollback by switching back to a previous image tag and traffic selector.

From a release-engineering viewpoint, two independent controls exist in this architecture:

1. **Artifact selection**: which image tag a deployment uses.
2. **Traffic routing**: which deployment the service selector points to.

Rollback can be achieved through routing alone (switch selector back to blue), which is fast. Artifact rollback (reverting a deployment to an older image) can additionally be used when preparing the next release cycle.

The repository includes Kubernetes manifests using local tags (for example, `devops-el:v1`) and an Ansible playbook that pulls from a registry tag (for example, `shreerakshahr/devops-el:v3`), demonstrating both local and registry-based workflows.

#### Docker Registry Integration

The CI pipeline is designed to push images to a container registry (such as Docker Hub). Deployment automation then pulls the desired tag in the target environment. This separation ensures that the deployment uses immutable artifacts produced by CI.

In this project, the Ansible playbook demonstrates registry-based deployment by pulling an image tag from Docker Hub and applying it to the green deployment. This models a standard practice where Kubernetes pulls images from a registry rather than relying only on local images.

### 5.3 Kubernetes Implementation

#### Kubernetes Cluster Setup

A Kubernetes cluster is required for execution. A local Kubernetes distribution (such as Minikube) is suitable for demonstration and academic evaluation. Namespaces are used to logically isolate backend and frontend resources.

The project uses a namespace-per-component approach (`backend` and `frontend`). This improves clarity during evaluation because resource queries remain focused. It also models a common industry practice where teams isolate workloads by namespaces to support governance and reduce accidental coupling between components.

Once the cluster is started, the expected initialization procedure is to create namespaces and apply the manifest file. The most important verification step is to confirm that blue deployments are running and green deployments are idle (scaled to zero), which demonstrates the blue-green “standby environment” concept.

#### Pods, Deployments, and Services

The Kubernetes manifests define two deployments per component: blue and green. Blue is initially active with at least one replica, while green is initially idle with zero replicas. Services are created to provide stable access. For the backend, a service routes to pods labeled by the active color.

For the backend, the deployments are labeled with `app: devops-el` and a color label. The service selects the active pods using the `color` label. This design makes the switch a single selector change rather than a change to the service name or endpoint. The key requirement is that both blue and green deployments are structurally identical, differing only in the image tag and the `color` label.

The backend service is defined as a LoadBalancer-type service so that it can be accessed conveniently in local Kubernetes distributions (e.g., through `minikube service`). A simplified excerpt of the service design is shown below.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: devops-el-lb
  namespace: backend
spec:
  type: LoadBalancer
  selector:
    app: devops-el
    color: blue
  ports:
    - port: 80
      targetPort: 3000
```

During a switch, only the `color` selector is updated. The port mapping remains unchanged, which ensures that clients do not need to update any configuration. The deployment manifests follow a similar pattern, with blue set to `replicas: 1` initially and green set to `replicas: 0`. The `replicas: 0` setting for green is a resource optimization and also provides a clear indicator that green is inactive prior to release.

The cluster state can be inspected using the following commands:

```bash
kubectl get deployments -n backend
kubectl get pods -n backend -o wide
kubectl get svc -n backend
```

Traffic switching is performed by patching the service selector from `color: blue` to `color: green`, causing the service to send traffic to the alternative deployment without changing service identity.

In selector-based switching, the service endpoint remains constant. The effect of switching can be observed through two independent signals: (i) the service selector value changes, and (ii) client requests begin receiving responses from the other version. This dual verification is useful in academic evaluation because it confirms both configuration correctness and runtime behavior.

A representative switching command is:

```bash
kubectl patch svc devops-el-lb -p '{"spec":{"selector":{"app":"devops-el","color":"green"}}}' -n backend
```

Rollback uses the same command with `color: blue`. In this project, rollback is additionally paired with scaling green down to zero replicas to reduce resource usage after a failed release.

#### ConfigMaps and Secrets

The current implementation does not require ConfigMaps or Secrets because application configuration is minimal and embedded within the application or static assets. For production-oriented extensions, environment variables, ConfigMaps (for non-sensitive configuration), and Secrets (for credentials) would be recommended.

One practical extension would be to externalize the backend URL used by the dashboard and provide it through a ConfigMap or by serving both frontend and backend under a single ingress hostname. Similarly, registry credentials should be handled via Secrets when deployments pull private images. These improvements increase portability but are not strictly required for demonstrating the core blue-green switching mechanism.

#### Horizontal Pod Autoscaling

Horizontal pod autoscaling is not enabled in the manifests because the primary goal is to demonstrate deterministic blue-green switching and rollback. Autoscaling can be introduced as an extension by defining resource requests/limits and an HPA policy targeting CPU or custom metrics.

Even without an autoscaler, the project demonstrates manual scaling as an operational activity. The green environment remains at `replicas: 0` until a release is initiated, after which it is scaled to a non-zero replica count. This makes the lifecycle of the inactive environment visible and easy to explain.

#### Rolling Updates and Rollbacks

Within a single deployment, Kubernetes supports rolling updates and rollback to previous ReplicaSet versions. However, blue-green deployment provides a different rollback mechanism: service selector switching. In this project, rollback is performed by switching the backend service selector back to blue and scaling green down to zero replicas, enabling rapid recovery without relying on in-place rollout rollback.

This approach decouples traffic routing from deployment history. Even if green is updated multiple times internally, rollback remains a constant-time operation at the service layer. For reliability engineering, this property is valuable because it reduces the number of moving parts during incident response.

### 5.4 Ansible Automation

#### Ansible Architecture and Inventory

Ansible execution is performed locally, using a simple inventory that targets `localhost` with local connection. The playbook interacts with the Kubernetes API through the `kubernetes.core` collection.

The inventory is intentionally minimal because the target of automation is the Kubernetes API rather than a fleet of SSH-managed servers. As a result, the Ansible controller machine (the workstation running the playbook) must have access to:

- A valid Kubernetes context (kubeconfig) for the cluster
- Docker CLI (for pulling images if required)
- The `kubernetes.core` Ansible collection

This execution model is consistent with modern Kubernetes operations where cluster changes are applied through API calls rather than logging into nodes.

#### Playbook Design

The playbook automates deployment into the green environment. It pulls the required image tag from a container registry, updates the green deployment image, scales the green deployment to the desired replica count, and patches the backend service selector to route traffic to green.

This approach keeps the operational workflow declarative and repeatable, while the actual switching mechanism remains a Kubernetes-native label selector update.

The playbook is parameterized through variables such as `namespace`, `deployment_name`, `image_tag`, and `replicas`. This supports a repeatable release cycle where the only required change is to pass a different image tag. For example, the same playbook can be used for successive releases by updating `image_tag` to the candidate version.

An example execution command is:

```bash
ansible-playbook -i ansible/inventory.ini ansible/deploy-green.yaml \
  -e image_tag=<registry>/devops-el:<tag>
```

In an academic demonstration, the evaluator can verify that green is activated and traffic is switched by inspecting the backend service selector and the deployment replica counts after the playbook completes.

#### Roles and Tasks

The playbook is organized as a task list rather than role-based decomposition, which is suitable for compact academic demonstrations. Tasks include image pull, deployment update, scaling, and service patching.

The following Ansible modules are central to the implementation:

- `kubernetes.core.k8s` for applying resource definitions (deployment image updates and service selector changes)
- `kubernetes.core.k8s_scale` for scaling the green deployment to a desired replica count

By using Kubernetes-aware modules, the playbook avoids brittle command parsing. It also makes the automation more maintainable and easier to extend with additional checks such as waiting for readiness or querying service endpoints.

#### Automating Docker Installation

Automating Docker installation is not included as a playbook task in the current implementation. In a broader infrastructure-as-code scope, Ansible could be used to install Docker and configure host prerequisites on target machines.

#### Automating Kubernetes Cluster Setup

Cluster provisioning is not automated in the current playbook and is expected to be handled by the selected Kubernetes environment setup process. For larger deployments, Ansible can provision Kubernetes components or bootstrap managed clusters depending on the environment.

#### Application Deployment using Ansible

Application deployment is achieved using Kubernetes API operations. The playbook updates the green deployment image and triggers activation through scaling. The service selector update completes the switch.

After running the playbook, a typical verification procedure is to:

1. Check that green replicas are running:

```bash
kubectl get deployments -n backend
```

2. Confirm service selector points to green:

```bash
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector}'
```

3. Validate endpoint behavior through curl requests from a client:

```bash
BACKEND_URL=$(minikube service devops-el-lb --url -n backend)
curl -i "$BACKEND_URL/api/status"
```

This procedure provides evidence that the automation changes are applied correctly and that the system exhibits expected behavior from the user’s point of view.

## 7. CI/CD Pipeline Design

### Continuous Integration Workflow

The CI workflow is implemented using Jenkins pipeline-as-code. The process includes pulling code from a source repository, building a Docker image, and tagging the image for traceability. A registry push stage publishes the artifact for deployment.

The pipeline uses a worker node agent label for execution. Standard Jenkins credentials management is used to store registry and repository credentials.

The Jenkinsfile represents pipeline-as-code. This is academically important because the pipeline itself becomes a version-controlled artifact, enabling repeatable evaluation. The pipeline file declares environment variables for the image name, repository URL, and credentials, which makes the same Jenkinsfile reusable across different machines by changing only Jenkins configuration.

Image tagging is treated as part of the CI correctness requirement. A tag derived from the Git revision provides traceability between source code and the built artifact. This traceability is essential when demonstrating rollback because it allows the system to revert to a prior known-good revision and to explain the rollback decision in a structured way.

### Automated Testing (Optional)

Automated testing is optional for this demonstration. The operational validation is performed using HTTP endpoint checks after deployment, which focuses on runtime correctness. For extended implementation, unit tests for backend handlers and smoke tests for critical API endpoints can be integrated into the pipeline before artifact publication.

Even when full unit test suites are not present, a practical CI improvement is to add a basic container smoke test stage. In such a stage, the pipeline runs the built image locally, performs a small set of `curl` requests against `/health` and `/api/status`, and fails the build if responses are incorrect. This provides early feedback and reduces the probability of deploying a faulty image into the green environment.

### Continuous Deployment Strategy

The CD strategy follows a blue-green model. The new image is deployed to green, validated by health and functional checks, and then traffic is switched to green by patching the service selector. If validation fails, traffic is reverted to blue and green is scaled down.

In the project workflow, deployment activation is automated using Ansible. The playbook updates the green deployment image, scales green up, and patches the service selector. After switching, monitoring is executed as a post-deployment verification step. This separation between “deployment action” and “release verification” mirrors real-world practices where a release is only accepted after a verification window.

This strategy provides rapid rollback and reduces the probability of downtime during releases.

### Pipeline Configuration Files

The repository includes a Jenkins pipeline file that automates CI tasks such as code checkout, Docker build, and registry push. Deployment and switching tasks are orchestrated using Ansible and shell scripts, which can be invoked as pipeline steps in a full end-to-end delivery pipeline.

Credential handling is intentionally externalized. Registry credentials and Git credentials are stored in Jenkins rather than in the repository. This prevents secret leakage and is aligned with secure CI/CD practices. For academic submissions, this also demonstrates awareness of security fundamentals in pipeline design.

### End-to-End Deployment Flow

Figure 3 shows the end-to-end deployment flow combining CI artifact production, green deployment activation, traffic switching, validation, and rollback.

**Figure 3: CI/CD Flow with Blue-Green Switching and Rollback**

```mermaid
flowchart TD
  A[Commit to Git] --> B[Jenkins: Checkout]
  B --> C[Jenkins: Build Docker Image]
  C --> D[Jenkins: Tag Image]
  D --> E[Jenkins: Push to Registry]
  E --> F[Ansible: Update Green Image]
  F --> G[Ansible: Scale Green Up]
  G --> H[Switch: Patch Service Selector to Green]
  H --> I[Monitor: HTTP Checks]
  I -->|Pass| J[Release Complete]
  I -->|Fail| K[Rollback: Patch Selector to Blue]
  K --> L[Scale Green Down]
```

The success path is characterized by consistent HTTP 200 responses for `/api/status` over the observation window, after which the release is considered accepted. The failure path is characterized by repeated non-200 responses, after which rollback is triggered by returning the service selector to blue and scaling green down. These two paths provide clear and demonstrable evidence that the project implements both safe deployment and automated recovery.

In a typical demonstration run, the following sequence is executed:

1. **Baseline verification (Blue active):** The backend service selector is confirmed as `color: blue`, and the dashboard displays the blue version. The endpoint `/api/status` returns HTTP 200.
2. **Candidate preparation (Green activation):** The green deployment is updated to the candidate image tag and scaled up from 0 replicas. This step is performed using the Ansible playbook so that the procedure is repeatable.
3. **Traffic switch:** The backend service selector is patched to `color: green`. At this moment, requests begin routing to green.
4. **Verification window:** The monitoring script runs repeated functional checks against `/api/status`. The goal is to observe sustained correctness rather than a single successful response.
5. **Decision:** If the verification window passes, the release remains on green. If failures exceed the threshold, rollback is executed automatically.

This sequence maps directly onto common release engineering concepts: prepare in isolation, switch routing, observe, and rollback if necessary. It also provides clear points for collecting evidence (Jenkins logs, Ansible output, Kubernetes state, and HTTP responses) required for academic reporting.

## 8. Results and Screenshots

The implemented workflow demonstrates controlled environment switching and rollback using Kubernetes service selectors. Successful operation is verified through the frontend dashboard and through automated API checks.

The results are evaluated against three measurable criteria. First, the service identity must remain constant (the service name and endpoint remain stable while switching). Second, traffic must be routable to either blue or green by changing only the selector. Third, rollback must be executable automatically based on observed runtime failures.

Evidence is collected from CI logs (artifact creation), Kubernetes cluster state (deployments, services, selectors), and application behavior (HTTP responses and dashboard view). This multi-layer evidence is important because a correct DevOps workflow must be correct at both infrastructure and application levels.

### Docker Image Build Output

Docker image build results are observable through the CI pipeline logs, showing reproducible builds and versioned tags.

For documentation purposes, the build output is typically summarized by showing that the base image is pulled, the application file is copied, and the final image is tagged. A short excerpt of the expected output pattern is shown below.

```text
Step 1/5 : FROM node:18-alpine
 ---> <base-image-id>
Step 2/5 : WORKDIR /app
 ---> Running in <container-id>
Step 3/5 : COPY app.js .
 ---> <layer-id>
Successfully built <final-image-id>
Successfully tagged devops-el:v1
```

In a registry-based workflow, Jenkins logs also show the pushed tag and repository, providing traceable evidence that the artifact is published for later deployment.

### Kubernetes Deployment Status

Kubernetes deployment status is observable through cluster queries that confirm the active replica counts for blue and green deployments.

The expected initial state is blue active and green idle. This confirms that the system maintains a standby environment without consuming resources unnecessarily.

```text
NAME             READY   UP-TO-DATE   AVAILABLE   AGE
devops-el-blue   1/1     1            1           <time>
devops-el-green  0/0     0            0           <time>
```

After activating green, the expected result is that `devops-el-green` becomes available. After rollback (if triggered), green returns to `0/0`. This behavior demonstrates both activation and deactivation as part of the release lifecycle.

The frontend namespace demonstrates a similar pattern (blue active, green idle), which is useful for evaluation because it shows consistent architecture across components.

### Service Access and Load Balancing

Service access is verified through the LoadBalancer service endpoints provided by the local Kubernetes environment.

In a Minikube-based setup, the stable backend endpoint is obtained through `minikube service` and then validated using `curl`. The most important observation is that the endpoint remains stable even when traffic is switched.

```bash
BACKEND_URL=$(minikube service devops-el-lb --url -n backend)
curl -s "$BACKEND_URL/"
curl -s "$BACKEND_URL/health"
curl -i "$BACKEND_URL/api/status"
```

To verify the switch at the Kubernetes configuration level, the service selector is inspected before and after switching. The selector should change from `color: blue` to `color: green`.

```bash
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector}'
```

An example selector output before switching is:

```text
map[app:devops-el color:blue]
```

After switching to green, the selector output is expected to show:

```text
map[app:devops-el color:green]
```

These outputs provide simple but strong evidence that traffic routing is controlled by cluster configuration rather than by client changes.

### Ansible Playbook Execution Output

The Ansible playbook execution produces deterministic outputs for image update, scaling actions, and service selector changes, confirming that traffic switching is applied through the Kubernetes API.

The playbook’s effect is best summarized by the change in deployment readiness and service selector values. A typical Ansible run ends with a recap indicating no failures:

```text
PLAY RECAP *********************************************************************
localhost                  : ok=<n>  changed=<m>  unreachable=0  failed=0
```

During evaluation, it is recommended to capture the Ansible output for the tasks that update the deployment image, scale the deployment, and patch the service selector, as these correspond directly to the release procedure.

### CI/CD Pipeline Execution Results

Monitoring validation results are captured by the monitoring script, which records endpoint status codes across multiple checks and triggers rollback when the error threshold is exceeded.

The monitoring script performs repeated checks against `/api/status` and increments an error counter when responses are not HTTP 200. If the number of failures exceeds the threshold, the script triggers rollback by patching the service selector back to blue and scaling green to zero. This models a simplified but meaningful operational policy.

The monitoring behavior can be summarized as:

1. Sample `/api/status` three times with 10-second intervals.
2. If failures > 1, rollback is executed.

For academic evidence, the evaluator can record the HTTP codes observed during the monitoring window and the resulting selector/replica changes.

An example observation sequence (illustrative) is shown below:

```text
Check 1: /api/status -> 200
Check 2: /api/status -> 404
Check 3: /api/status -> 404
Error threshold exceeded -> initiating rollback
```

After rollback, the expected cluster state is:

- Backend service selector points to `color: blue`
- Green backend deployment is scaled to `0` replicas

This can be verified using:

```bash
kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector}'
kubectl get deployment devops-el-green -n backend
```

Figure 4 illustrates the monitoring and validation workflow used to decide release acceptance or rollback.

**Figure 4: Monitoring and Validation Workflow**

```mermaid
flowchart LR
  S[After Switch to Green] --> C1[Check /api/status]
  C1 --> C2[Wait 10s]
  C2 --> C3[Check /api/status]
  C3 --> C4[Wait 10s]
  C4 --> C5[Check /api/status]
  C5 --> D{Errors > Threshold?}
  D -->|No| OK[Keep Green Active]
  D -->|Yes| RB[Rollback to Blue + Scale Green to 0]
```

Screenshots captured during evaluation typically include the Jenkins pipeline execution view, Kubernetes resource status output (deployments and services), and the frontend dashboard showing version and endpoint status changes before and after switching.

## 9. Advantages and Limitations

### Benefits of Docker + Kubernetes + Ansible Integration

The integrated approach provides reproducible builds and predictable deployments. Docker ensures consistent runtime packaging and isolates dependencies. Kubernetes provides a robust orchestration model with service-based routing and label-driven traffic switching. Ansible provides repeatable, auditable deployment actions and reduces manual operational steps.

The blue-green strategy minimizes downtime risk and simplifies rollback by relying on traffic switching rather than in-place mutation of the live environment. Monitoring-driven rollback increases reliability by enforcing functional validation after the switch.

From an engineering standpoint, the primary advantage is the clear separation between artifact creation and release activation. Docker images represent immutable artifacts, while Kubernetes and Ansible provide controlled mechanisms for deploying and routing traffic to those artifacts. This separation makes the system easier to reason about during evaluation and reduces the number of variables that can cause deployment failures.

Another advantage is observability and auditability. Kubernetes exposes the current state of deployments and services via standard queries, and Ansible provides structured logs of actions performed. Together, these properties support reproducible demonstrations and clear reporting, which are important in academic submissions.

Finally, the approach supports extensibility. The same blue-green pattern can be applied to additional services, and the automation can be enhanced with readiness checks, automated tests, and more advanced traffic management mechanisms without changing the fundamental design.

### Limitations and Challenges Faced

The demonstration prioritizes clarity over completeness. The absence of readiness probes, resource constraints, and autoscaling policies limits production realism. The frontend configuration may require environment-specific backend URLs in local Kubernetes environments, which can reduce portability unless parameterized. Additionally, cluster provisioning and infrastructure installation are not automated within the Ansible workflow, and are assumed to be handled by the local environment setup.

The selector-based switching method also assumes that the green environment is ready at switch time. In production-grade implementations, readiness probes and explicit “wait until ready” steps are typically included to ensure that traffic is never routed to unready pods. Adding such checks would improve robustness but would also increase the complexity of the demonstration.

The CI pipeline in the repository primarily addresses image build and registry push. A complete end-to-end pipeline for continuous delivery would include green deployment activation, traffic switching, monitoring, and automated rollback as pipeline stages. This project provides those mechanisms through Ansible and scripts, and the pipeline can be extended to invoke them directly.

The monitoring workflow is intentionally minimal. It uses HTTP status codes from a single endpoint and does not include metrics aggregation, alerting, or logging pipelines. While sufficient for demonstrating automated rollback, it can be improved by integrating observability tools and by defining richer acceptance criteria.

## 10. Conclusion

### Summary of Work

This project implements an academic demonstration of blue-green deployment using Docker for containerization, Kubernetes for orchestration and traffic routing, Ansible for deployment automation, and Jenkins for CI automation. The system maintains separate blue and green deployments and switches traffic by patching Kubernetes service selectors.

The project demonstrates a complete release lifecycle: artifact creation, environment activation, traffic switching, verification, and rollback. The workflow is designed to be executed repeatedly, enabling evaluators to observe consistent behavior and confirm that the system is engineered rather than manually configured.

### Key Outcomes

The outcome is a functional deployment workflow that supports controlled releases and rapid rollback. Validation is performed using application endpoint checks, and rollback is executed automatically when the defined error threshold is exceeded.

In addition, the project provides a clear mapping between DevOps concepts and concrete implementation artifacts: Dockerfiles define reproducible builds, Kubernetes manifests define runtime topology, Ansible playbooks define operational actions, Jenkinsfile defines CI automation, and the monitoring script defines post-release verification logic.

### Learning Experience

The implementation reinforces key DevOps concepts including immutable artifacts, declarative infrastructure and deployment configuration, environment parity, and operational validation. The project provides a structured foundation that can be extended with additional controls such as readiness probes, automated tests, autoscaling, and more robust configuration management.

Future work could include integrating readiness and liveness probes, adding a pipeline stage for automated smoke testing, parameterizing the frontend backend URL using Kubernetes-native configuration, and integrating metrics/logging tools for deeper observability. These improvements would move the demonstration closer to production-grade quality while retaining the central blue-green switching mechanism.

## References

1. Docker Documentation. https://docs.docker.com/
2. Kubernetes Documentation. https://kubernetes.io/docs/
3. Kubernetes: Deployments. https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
4. Kubernetes: Services. https://kubernetes.io/docs/concepts/services-networking/service/
5. Jenkins User Documentation. https://www.jenkins.io/doc/
6. Jenkins Pipeline Syntax. https://www.jenkins.io/doc/book/pipeline/syntax/
7. Ansible Documentation. https://docs.ansible.com/
8. Ansible Kubernetes Collection (`kubernetes.core`). https://docs.ansible.com/ansible/latest/collections/kubernetes/core/
9. Minikube Documentation. https://minikube.sigs.k8s.io/docs/
10. Blue-Green Deployment (general concept). https://martinfowler.com/bliki/BlueGreenDeployment.html

### List of Figures

| Figure No. | Figure Name                                            | Page No. |
| ---------- | ------------------------------------------------------ | -------- |
| Figure 1   | High-Level System Architecture (Blue-Green Deployment) | -        |
| Figure 2   | DevOps Toolchain Architecture                          | -        |
| Figure 3   | CI/CD Flow with Blue-Green Switching and Rollback      | -        |
| Figure 4   | Monitoring and Validation Workflow                     | -        |

### List of Tables

| Table No. | Table Name               | Page No. |
| --------- | ------------------------ | -------- |
| Table 1   | Technology Stack Summary | -        |
