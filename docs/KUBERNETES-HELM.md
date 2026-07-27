# Kubernetes and Helm Documentation

## 1. Overview

Kubernetes is used as the target container orchestration platform for the Track System application.

The production environment is designed to run on:

```text
Amazon Elastic Kubernetes Service (Amazon EKS)
```

Helm is used to package, configure, validate, and deploy the application Kubernetes resources.

The main application Helm chart is located at:

```text
track-system/
```

---

# 2. Target Kubernetes Architecture

The application architecture inside EKS is:

```text
                 Internet
                    |
                    v
          Application Load Balancer
                    |
          +---------+---------+
          |                   |
          v                   v
     Frontend Service     Backend Service
        ClusterIP            ClusterIP
          |                   |
          v                   v
     Frontend Pods        Backend Pods
       React/Nginx        Node.js/Express
                              |
                              v
                     Amazon RDS PostgreSQL
```

The backend also communicates with:

```text
AWS Secrets Manager
```

through:

```text
EKS Pod Identity
```

---

# 3. Application Namespace

The application is designed to run in:

```text
track-system
```

namespace.

Helm values:

```yaml
namespace: "track-system"
```

The backend Kubernetes ServiceAccount is also created in this namespace.

---

# 4. Helm Chart Structure

The Track System Helm chart contains:

```text
track-system/
│
├── Chart.yaml
├── values.yaml
│
└── templates/
    ├── _helpers.tpl
    ├── backend-deployment.yaml
    ├── backend-service.yaml
    ├── backend-serviceaccount.yaml
    ├── secret-provider-class.yaml
    ├── frontend-deployment.yaml
    ├── frontend-service.yaml
    └── ingress.yaml
```

---

# 5. Chart Metadata

File:

```text
track-system/Chart.yaml
```

The chart identifies the Track System application and describes the target EKS deployment.

Example:

```yaml
apiVersion: v2
name: track-system
description: Helm chart for deploying the Track System frontend and backend on Amazon EKS with Amazon RDS and AWS Secrets Manager.
type: application
version: 0.2.0
appVersion: "1.0.0"
```

---

# 6. Helm Values

Main configuration file:

```text
track-system/values.yaml
```

The values file controls:

- AWS region
- RDS endpoint
- Secrets Manager secret ARN
- Backend image
- Backend replica count
- Frontend image
- Frontend replica count
- Service configuration
- Kubernetes ServiceAccount
- Resource requests and limits
- AWS Secrets integration
- Application Load Balancer Ingress

---

# 7. AWS Configuration Values

The chart contains AWS runtime placeholders.

Example:

```yaml
aws:
  region: "eu-central-1"

  rdsEndpoint: "REPLACE_WITH_RDS_ENDPOINT"

  databaseSecretArn: "REPLACE_WITH_DATABASE_SECRET_ARN"
```

These values are intentionally not hardcoded to real AWS infrastructure.

They are expected to be supplied after Terraform infrastructure provisioning.

---

# 8. Application Images

The backend and frontend image repositories are also externalized.

Backend:

```yaml
backend:
  image:
    repository: "REPLACE_WITH_BACKEND_ECR_REPOSITORY"
    tag: "latest"
```

Frontend:

```yaml
frontend:
  image:
    repository: "REPLACE_WITH_FRONTEND_ECR_REPOSITORY"
    tag: "latest"
```

In CI/CD, the repository and tag values are overridden dynamically.

---

# 9. Dynamic Image Versioning

GitHub Actions uses the Git commit SHA as the Docker image tag.

Example:

```text
track-system-backend:<git-sha>
track-system-frontend:<git-sha>
```

During deployment, Helm receives the image tag dynamically.

Conceptual flow:

```text
Git Commit
    |
    v
Docker Build
    |
    v
Amazon ECR
    |
    v
Helm --set image.tag=<git-sha>
    |
    v
Kubernetes Deployment
```

This provides deployment traceability.

---

# 10. Backend Deployment

File:

```text
track-system/templates/backend-deployment.yaml
```

The backend deployment runs the Node.js/Express application.

Configured replica count:

```yaml
replicaCount: 2
```

This replaces the original configuration where the backend replica count was zero.

---

# 11. Backend Container Port

The backend application exposes:

```text
8000
```

Example:

```yaml
ports:
  - name: http
    containerPort: 8000
```

---

# 12. Backend ServiceAccount

The backend deployment uses:

```text
track-system-backend
```

ServiceAccount.

Template:

```text
track-system/templates/backend-serviceaccount.yaml
```

The Pod specification references:

```yaml
serviceAccountName: track-system-backend
```

This ServiceAccount matches the EKS Pod Identity association prepared in Terraform.

---

# 13. Backend Environment Configuration

The backend requires runtime variables including:

```text
PORT
DB_HOST
DB_PORT
DB_USER
DB_PASSWORD
DB_NAME
DB_SSL
JWT_SECRET
```

The RDS endpoint is supplied separately through Helm:

```text
DB_HOST
    ↓
Amazon RDS Endpoint
```

Sensitive values are obtained through the secret integration.

---

# 14. Database Architecture

PostgreSQL is not deployed as a Kubernetes Deployment in the production architecture.

The original application Helm resources for an in-cluster PostgreSQL database were removed.

Removed application database resources include:

```text
database-deployment.yaml
database-service.yaml
database-pvc.yaml
```

The target production database is:

```text
Amazon RDS PostgreSQL
```

This aligns the application deployment with the target AWS architecture.

---

# 15. Local Database vs Production Database

The project uses different database implementations according to environment.

## Local Docker Testing

```text
PostgreSQL Docker Container
```

was used to validate the full application locally.

## AWS Production Design

```text
Amazon RDS PostgreSQL
```

is used as the target production database.

No PostgreSQL application Pod is required inside EKS.

---

# 16. Backend Service

File:

```text
track-system/templates/backend-service.yaml
```

The backend Service is named:

```text
backend
```

Service type:

```text
ClusterIP
```

Port:

```text
8000
```

The predictable service name also supports internal DNS resolution.

Example:

```text
backend.track-system.svc.cluster.local
```

---

# 17. Frontend Deployment

File:

```text
track-system/templates/frontend-deployment.yaml
```

The frontend deployment runs the production Nginx container.

Replica count:

```yaml
replicaCount: 2
```

The frontend image contains the compiled React/Vite application.

---

# 18. Frontend Service

File:

```text
track-system/templates/frontend-service.yaml
```

Service name:

```text
frontend
```

Service type:

```text
ClusterIP
```

Service port:

```text
80
```

The frontend therefore remains internal to the cluster and is exposed externally through the Application Load Balancer.

---

# 19. Why ClusterIP Is Used

Both application services use:

```text
ClusterIP
```

rather than directly exposing each workload through NodePort.

External traffic is handled by the AWS Application Load Balancer.

Conceptually:

```text
Internet
   |
   v
ALB
   |
   +------> frontend ClusterIP
   |
   +------> backend ClusterIP
```

---

# 20. Kubernetes Ingress

File:

```text
track-system/templates/ingress.yaml
```

The application uses Kubernetes Ingress to describe external routing.

Ingress class:

```yaml
ingressClassName: "alb"
```

This instructs the AWS Load Balancer Controller to process the Ingress.

---

# 21. ALB Configuration

Important Ingress annotations include:

```yaml
alb.ingress.kubernetes.io/scheme: "internet-facing"
alb.ingress.kubernetes.io/target-type: "ip"
alb.ingress.kubernetes.io/listen-ports: '[{"HTTP":80}]'
```

Target type:

```text
ip
```

allows the load balancer to target Kubernetes Pod IP addresses.

---

# 22. Application Routing

The Ingress contains two main routes.

API traffic:

```text
/api
   |
   v
backend Service
   |
   v
Backend Pods
```

Frontend traffic:

```text
/
 |
 v
frontend Service
 |
 v
Frontend Pods
```

---

# 23. Route 53 Integration

The production traffic architecture is designed as:

```text
Application Domain
        |
        v
Amazon Route 53
        |
        v
Application Load Balancer
        |
        v
Kubernetes Ingress
```

Route 53 infrastructure is prepared separately using Terraform.

A real domain is required before the DNS configuration can be enabled.

---

# 24. AWS Load Balancer Controller

The Kubernetes Ingress depends on the AWS Load Balancer Controller in the target EKS environment.

Terraform prepares:

```text
IAM Policy
IAM Role
EKS Pod Identity Association
```

for the controller.

Expected Kubernetes ServiceAccount:

```text
aws-load-balancer-controller
```

Namespace:

```text
kube-system
```

---

# 25. Load Balancer Controller Installation

The Terraform code prepares AWS-side IAM permissions for the controller.

The controller software itself must still be installed into the real EKS cluster before the application Ingress can provision an ALB.

Typical target deployment flow:

```text
EKS Cluster
     |
     v
Install AWS Load Balancer Controller
     |
     v
Create Track System Ingress
     |
     v
Controller Detects Ingress
     |
     v
AWS ALB Provisioned
```

This live installation is AWS-dependent and was not executed in the local validation environment.

---

# 26. AWS Secrets Manager Integration

The backend is designed to retrieve runtime secrets from:

```text
AWS Secrets Manager
```

The application does not use the original hardcoded backend Kubernetes secret.

The previous hardcoded secret template was removed.

---

# 27. SecretProviderClass

Template:

```text
track-system/templates/secret-provider-class.yaml
```

Resource:

```text
SecretProviderClass
```

The resource configures the AWS Secrets Store CSI provider.

It references:

```text
databaseSecretArn
```

from Helm values.

---

# 28. EKS Pod Identity for Secrets

The SecretProviderClass uses:

```yaml
usePodIdentity: "true"
```

This allows the backend Pod to use its associated AWS IAM role without embedding static AWS access keys.

Authentication flow:

```text
Backend Pod
     |
     v
track-system-backend ServiceAccount
     |
     v
EKS Pod Identity
     |
     v
IAM Role
     |
     v
AWS Secrets Manager
```

---

# 29. Secret JSON Fields

The AWS secret contains fields including:

```text
username
password
dbname
port
jwtSecret
```

The SecretProviderClass maps these fields to runtime secret values.

Example mapping:

```text
username  → DB_USER
password  → DB_PASSWORD
dbname    → DB_NAME
port      → DB_PORT
jwtSecret → JWT_SECRET
```

---

# 30. Kubernetes Secret Synchronization

The Secrets Store configuration prepares a Kubernetes Secret named:

```text
track-system-backend-runtime
```

The backend Deployment references the synchronized keys using:

```yaml
secretKeyRef:
```

This allows the application to consume the values as environment variables.

---

# 31. Secret Mount

The backend Pod also mounts the Secrets Store CSI volume.

Example location:

```text
/mnt/secrets-store
```

The volume uses:

```text
secrets-store.csi.k8s.io
```

driver.

---

# 32. Required Secrets Store Components

A real EKS deployment requires the supporting Kubernetes components to be installed in the cluster.

These include:

```text
Secrets Store CSI Driver
AWS Secrets and Configuration Provider
```

The application Helm chart defines the application-side `SecretProviderClass`, but these cluster-level components must exist before the backend secret mount can function.

This installation is part of the AWS-dependent deployment preparation.

---

# 33. Backend Health Probe

The backend exposes:

```text
/health
```

The Kubernetes Deployment uses this endpoint for health validation.

Liveness example:

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: http
```

---

# 34. Readiness Probe

The same health endpoint is used for readiness validation.

Conceptually:

```text
Pod Starts
   |
   v
Readiness Probe
   |
   +-- PASS → Pod receives Service traffic
   |
   +-- FAIL → Pod is not considered ready
```

---

# 35. Liveness Probe

Liveness probes allow Kubernetes to determine whether the running application remains healthy.

Conceptually:

```text
Backend Pod
    |
    v
/health
    |
    +-- Healthy
    |
    +-- Repeated Failure → Kubernetes restart behavior
```

---

# 36. Prometheus Pod Annotations

The backend Pod contains Prometheus annotations.

Example:

```yaml
prometheus.io/scrape: "true"
prometheus.io/path: "/metrics"
prometheus.io/port: "8000"
```

The application also has an explicit Prometheus scrape configuration in the monitoring Helm values.

Backend metrics endpoint:

```text
/metrics
```

---

# 37. Resource Requests

The backend specifies resource requests.

Example:

```yaml
requests:
  cpu: "100m"
  memory: "128Mi"
```

The frontend also defines smaller baseline resource requests.

Resource requests help Kubernetes schedule workloads according to expected minimum resource requirements.

---

# 38. Resource Limits

Backend example:

```yaml
limits:
  cpu: "500m"
  memory: "512Mi"
```

Frontend example:

```yaml
limits:
  cpu: "250m"
  memory: "256Mi"
```

Limits help prevent an individual application container from consuming unrestricted node resources.

---

# 39. Replica Configuration

Application defaults:

```text
Backend replicas:  2
Frontend replicas: 2
```

Multiple replicas provide a basic high-availability foundation at the application workload level.

The actual number can later be adjusted through Helm values.

---

# 40. Image Pull Policy

Application images use:

```text
IfNotPresent
```

as the configured image pull policy.

Images are versioned using unique Git SHA tags in CI/CD.

---

# 41. Helm Lint

The application chart was validated locally using:

```bash
helm lint ./track-system
```

Successful result:

```text
1 chart(s) linted, 0 chart(s) failed
```

This verifies the chart structure and template syntax.

---

# 42. Helm Template

Kubernetes resources were also rendered locally using:

```bash
helm template track-system ./track-system \
  --namespace track-system
```

This renders the manifests without connecting to a Kubernetes cluster.

The command allows templates to be reviewed before live deployment.

---

# 43. Why Local Helm Validation Is Important

Local validation can identify issues including:

```text
Invalid YAML
Missing Helm values
Broken template expressions
Incorrect indentation
Missing template helpers
```

before EKS infrastructure is available.

---

# 44. Helm Deployment Command

The target deployment command used by GitHub Actions is conceptually:

```bash
helm upgrade \
  --install track-system \
  ./track-system \
  --namespace track-system \
  --create-namespace
```

The CI/CD pipeline additionally overrides image and AWS runtime values.

---

# 45. Dynamic Deployment Values

During production deployment GitHub Actions supplies values such as:

```text
Backend ECR Repository
Frontend ECR Repository
Git SHA Image Tag
AWS Region
RDS Endpoint
Secrets Manager ARN
```

Example:

```bash
--set backend.image.tag="${IMAGE_TAG}"
--set frontend.image.tag="${IMAGE_TAG}"
```

---

# 46. Helm Upgrade Strategy

Using:

```text
helm upgrade --install
```

supports both situations:

```text
Release does not exist
        ↓
Install

Release already exists
        ↓
Upgrade
```

This provides an idempotent deployment command suitable for CI/CD.

---

# 47. Deployment Waiting

The application pipeline includes:

```text
--wait
```

with a deployment timeout.

This causes Helm to wait for supported Kubernetes resources to become ready before reporting successful deployment.

---

# 48. EKS Deployment Verification

After a real deployment, the intended validation commands include:

```bash
kubectl get pods -n track-system
```

Expected application workloads:

```text
Frontend Pods
Backend Pods
```

---

# 49. Service Verification

Command:

```bash
kubectl get services -n track-system
```

Expected services:

```text
frontend
backend
```

Both application services should be:

```text
ClusterIP
```

---

# 50. Ingress Verification

Command:

```bash
kubectl get ingress -n track-system
```

After the AWS Load Balancer Controller provisions the ALB, the Ingress should receive an AWS load-balancer address.

This requires a live AWS/EKS environment.

---

# 51. Pod Verification

A production troubleshooting workflow would include:

```bash
kubectl describe pod <pod-name> -n track-system
```

and:

```bash
kubectl logs <pod-name> -n track-system
```

These commands help diagnose:

- Image pull errors
- Secrets mount problems
- Database connectivity problems
- Health probe failures
- Application startup errors

---

# 52. Backend-to-RDS Flow

The intended production flow is:

```text
Backend Pod
     |
     | DB_HOST
     v
RDS Endpoint
     |
     | TCP 5432
     v
Amazon RDS PostgreSQL
```

Network access is controlled by Terraform security groups.

---

# 53. Backend-to-Secrets Flow

The intended runtime secret flow is:

```text
Backend Pod
     |
     v
Kubernetes ServiceAccount
     |
     v
EKS Pod Identity
     |
     v
IAM Role
     |
     v
Secrets Manager
     |
     v
Database Credentials
```

This keeps permanent AWS access keys out of the application manifest.

---

# 54. External Request Flow

Complete production request flow:

```text
Internet Client
      |
      v
Route 53
      |
      v
AWS Application Load Balancer
      |
      v
Kubernetes Ingress
      |
      +-------------------+
      |                   |
      v                   v
Frontend Service     Backend Service
      |                   |
      v                   v
Frontend Pods        Backend Pods
                          |
                          v
                    Amazon RDS
```

---

# 55. Frontend API Routing

The application supports API routing at:

```text
/api
```

The ALB Ingress can route `/api` directly to the backend Service.

The Nginx configuration inside the frontend image also contains backend proxy support for environments where `/api` requests reach Nginx.

---

# 56. Kubernetes Security Considerations

The application Kubernetes design follows several security principles:

- Application services remain ClusterIP.
- EKS worker nodes are designed for private subnets.
- RDS remains outside Kubernetes as a managed AWS service.
- Database credentials are not committed in Helm values.
- AWS access uses Pod Identity.
- Backend resources have explicit requests and limits.
- Backend health is checked using readiness and liveness probes.
- External traffic enters through a managed ALB rather than direct Pod exposure.

---

# 57. Removed In-Cluster Database Design

The original chart contained an application-managed PostgreSQL workload with:

```text
Database Deployment
Database Service
PersistentVolumeClaim
```

This was not retained as the target production database design.

Reason:

```text
Assignment Architecture
        ↓
Amazon RDS PostgreSQL
```

Therefore the final application chart focuses on:

```text
Frontend
Backend
RDS Connection
Secrets Integration
ALB Ingress
```

---

# 58. Monitoring Namespace

Prometheus and Grafana are not installed into the Track System application namespace.

They are designed to run in:

```text
monitoring
```

namespace.

This keeps monitoring components logically separated from application workloads.

---

# 59. Local Validation Status

The following Kubernetes/Helm validation has been successfully completed:

| Check | Status |
|---|---|
| Application Helm lint | PASS |
| Application Helm template | PASS |
| Backend Service configuration | PASS |
| Frontend Service configuration | PASS |
| ALB Ingress template | PASS |
| Backend ServiceAccount template | PASS |
| SecretProviderClass template | PASS |
| Prometheus Helm lint | PASS |
| Grafana Helm lint | PASS |

---

# 60. Live Deployment Status

The Kubernetes manifests are prepared and locally validated.

A live EKS deployment was not claimed as completed because the current development environment does not have an authorized AWS account.

Therefore:

```text
Helm Configuration        COMPLETE
Local Helm Validation     COMPLETE
GitHub CI Validation      COMPLETE

Live EKS Installation     AWS ACCOUNT REQUIRED
Live ALB Provisioning     AWS ACCOUNT REQUIRED
Live RDS Connection       AWS ACCOUNT REQUIRED
```

This distinction keeps the project documentation technically accurate.

---

# 61. Production Deployment Prerequisites

Before deploying the Helm chart to AWS, the following infrastructure must exist:

```text
Amazon EKS Cluster
EKS Managed Worker Nodes
Amazon ECR Repositories
Amazon RDS PostgreSQL
AWS Secrets Manager Secret
EKS Pod Identity Agent
Backend Pod Identity Association
AWS Load Balancer Controller
Secrets Store CSI Driver
AWS Secrets Provider
```

The deployment pipeline must also have valid AWS permissions.

---

# 62. Recommended Deployment Order

Target order:

```text
1. Provision AWS infrastructure
        ↓
2. Configure kubectl for EKS
        ↓
3. Install EKS cluster-level add-ons
        ↓
4. Install AWS Load Balancer Controller
        ↓
5. Install Secrets Store CSI components
        ↓
6. Build application Docker images
        ↓
7. Push images to Amazon ECR
        ↓
8. Deploy Track System using Helm
        ↓
9. Verify application Pods
        ↓
10. Verify Services
        ↓
11. Verify ALB Ingress
        ↓
12. Verify RDS connectivity
        ↓
13. Deploy monitoring stack
```

---

# 63. Useful Helm Commands

Lint:

```bash
helm lint ./track-system
```

Render:

```bash
helm template track-system ./track-system \
  --namespace track-system
```

Install:

```bash
helm upgrade \
  --install track-system \
  ./track-system \
  --namespace track-system \
  --create-namespace
```

List releases:

```bash
helm list -n track-system
```

Check release status:

```bash
helm status track-system -n track-system
```

Remove release:

```bash
helm uninstall track-system -n track-system
```

---

# 64. Useful Kubernetes Commands

Pods:

```bash
kubectl get pods -n track-system
```

Services:

```bash
kubectl get svc -n track-system
```

Ingress:

```bash
kubectl get ingress -n track-system
```

Deployment:

```bash
kubectl get deployments -n track-system
```

Logs:

```bash
kubectl logs <pod-name> -n track-system
```

Describe:

```bash
kubectl describe pod <pod-name> -n track-system
```

---

# 65. Summary

Helm provides the deployment layer between the application containers and Amazon EKS.

The final Kubernetes design uses:

```text
Frontend Deployment
        +
Frontend ClusterIP Service
        +
Backend Deployment
        +
Backend ClusterIP Service
        +
Backend ServiceAccount
        +
AWS SecretProviderClass
        +
ALB Ingress
```

The database remains a managed AWS service:

```text
Amazon RDS PostgreSQL
```

and sensitive runtime configuration is designed to be obtained through:

```text
AWS Secrets Manager
+
EKS Pod Identity
+
Secrets Store CSI
```

The chart has been locally linted and rendered successfully and is structured for deployment to a provisioned Amazon EKS environment.