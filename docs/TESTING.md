# Testing and Validation Documentation

## 1. Overview

This document records the testing and validation activities completed for the Track System DevOps graduation project.

The purpose of this document is to clearly distinguish between:

```text
Successfully Executed and Validated
```

and:

```text
Prepared but Requires AWS Execution
```

This distinction is important because the current development environment does not have an authorized AWS account.

No AWS resource is documented as successfully deployed unless it was actually provisioned and verified.

---

# 2. Validation Strategy

The project was validated at several layers:

```text
Application
     ↓
Docker
     ↓
Terraform
     ↓
Helm / Kubernetes
     ↓
CI/CD
     ↓
Monitoring
```

The validation approach was designed to detect configuration problems before live AWS infrastructure is available.

---

# 3. Validation Status Legend

The following status values are used throughout this document.

| Status | Meaning |
|---|---|
| `PASS` | Command or test was executed successfully |
| `PREPARED` | Configuration exists and passed static/local validation |
| `SKIPPED` | Intentionally not executed |
| `AWS REQUIRED` | Requires a real AWS environment |
| `NOT CLAIMED` | No evidence exists for a live deployment |

---

# 4. High-Level Test Summary

| Area | Test | Result |
|---|---|---|
| Backend | Dependency installation | PASS |
| Backend | JavaScript syntax validation | PASS |
| Backend | Docker image build | PASS |
| Frontend | Dependency installation | PASS |
| Frontend | Production build | PASS |
| Frontend | Docker image build | PASS |
| Docker | Full local stack | PASS |
| Application | Registration | PASS |
| Application | Login | PASS |
| Application | Profile retrieval | PASS |
| Application | Leave retrieval | PASS |
| Backend | `/health` endpoint | PASS |
| Backend | `/metrics` endpoint | PASS |
| Terraform | Formatting | PASS |
| Terraform | Initialization without backend | PASS |
| Terraform | Configuration validation | PASS |
| Helm | Track System chart lint | PASS |
| Helm | Track System chart rendering | PASS |
| Monitoring | Prometheus lint | PASS |
| Monitoring | Prometheus rendering | PASS |
| Monitoring | Grafana lint | PASS |
| Monitoring | Grafana rendering | PASS |
| Monitoring | Dashboard JSON validation | PASS |
| CI/CD | Application validation | PASS |
| CI/CD | Docker image build job | PASS |
| AWS | Terraform apply | AWS REQUIRED |
| AWS | ECR push | AWS REQUIRED |
| AWS | EKS deployment | AWS REQUIRED |
| AWS | RDS live connection | AWS REQUIRED |
| AWS | ALB live provisioning | AWS REQUIRED |
| Monitoring | Live Grafana dashboard | AWS REQUIRED |

---

# 5. Local Environment

The main project was validated from:

```text
Windows
PowerShell
VS Code
Docker Desktop
```

Project directory:

```text
D:\DevOps\Finall Project DevOps\Final-Project-Digilians\Final-Project-Digilians
```

---

# 6. Tool Validation

## Terraform

Command:

```powershell
terraform version
```

Validated version:

```text
Terraform v1.15.8
```

Status:

```text
PASS
```

---

## Helm

Command:

```powershell
helm version
```

Validated Helm installation:

```text
Helm v4.2.2
```

Status:

```text
PASS
```

---

## AWS CLI

AWS CLI installation was validated.

Version used:

```text
aws-cli/2.36.8
```

Status:

```text
PASS - CLI installed
```

AWS authentication:

```text
NOT CONFIGURED
```

because no AWS account is available in the current environment.

---

# 7. Backend Dependency Validation

Backend directory:

```text
backend/
```

Command:

```powershell
cd backend
npm ci
```

Result:

```text
Dependencies installed successfully
```

Status:

```text
PASS
```

---

# 8. Backend Syntax Validation

Command:

```powershell
node --check app.js
```

Observed result:

```text
No syntax error output
```

A successful `node --check` normally exits without output.

Status:

```text
PASS
```

---

# 9. Frontend Dependency Validation

Frontend directory:

```text
frontend/
```

Command:

```powershell
npm ci
```

Result:

```text
Dependencies installed successfully
```

Status:

```text
PASS
```

---

# 10. Frontend Production Build

Command:

```powershell
npm run build
```

Observed result included a successful Vite build.

Example:

```text
vite building client environment for production...
modules transformed
built successfully
```

Status:

```text
PASS
```

---

# 11. npm Security Audit Findings

Existing application dependencies reported security findings during npm installation.

Frontend:

```text
7 vulnerabilities
```

Backend:

```text
9 vulnerabilities
```

These findings did not prevent the application build.

The command:

```text
npm audit fix --force
```

was intentionally not applied because forced dependency upgrades may introduce breaking application changes.

Status:

```text
DOCUMENTED
```

---

# 12. Backend Docker Build

Command:

```powershell
docker build -t track-system-backend:local .\backend
```

Result:

```text
Backend image built successfully
```

Status:

```text
PASS
```

---

# 13. Frontend Docker Build

Command:

```powershell
docker build -t track-system-frontend:local .\frontend
```

Result:

```text
Frontend multi-stage image built successfully
```

Status:

```text
PASS
```

---

# 14. Docker Image Verification

Command:

```powershell
docker images
```

Validated application images included:

```text
track-system-backend:local
track-system-frontend:local
```

Status:

```text
PASS
```

---

# 15. Backend Docker Build Issue and Resolution

The first backend Docker build exposed a dependency lock-file issue.

The Dockerfile uses:

```dockerfile
RUN npm ci --omit=dev
```

`npm ci` requires:

```text
package.json
```

and:

```text
package-lock.json
```

to be synchronized.

Resolution:

```powershell
cd backend
npm install
```

The lock file was synchronized and the Docker build was repeated.

Final result:

```text
PASS
```

---

# 16. Docker Network Validation

A dedicated application Docker network was created.

Command:

```powershell
docker network create track-system-network
```

Status:

```text
PASS
```

Purpose:

```text
Allow frontend, backend, and PostgreSQL containers
to communicate using container DNS names.
```

---

# 17. Local PostgreSQL Validation

A PostgreSQL container was used for local application testing.

Image:

```text
postgres:15-alpine
```

Configuration:

```text
Database: LeaveTrackDB
Port: 5432
```

The database container successfully reached the state:

```text
database system is ready to accept connections
```

Status:

```text
PASS
```

---

# 18. Backend Container Validation

The backend container was connected to:

```text
track-system-network
```

and configured to use:

```text
postgres-db
```

as its local database hostname.

Backend logs reported:

```text
Server running on port 8000
```

Status:

```text
PASS
```

---

# 19. Frontend Container Validation

The frontend container exposed:

```text
container port 80
```

through:

```text
localhost:8080
```

Browser URL:

```text
http://localhost:8080
```

The frontend application loaded successfully.

Status:

```text
PASS
```

---

# 20. Backend Health Test

Endpoint:

```text
http://localhost:8000/health
```

The endpoint responded successfully during local validation.

Status:

```text
PASS
```

---

# 21. Backend Metrics Test

Endpoint:

```text
http://localhost:8000/metrics
```

Prometheus-compatible metrics were accessible.

Status:

```text
PASS
```

This confirmed that the backend can expose metrics for Prometheus.

---

# 22. Registration Test

A user registration operation was performed through the locally containerized application.

Backend response:

```text
POST /register
```

Observed HTTP result:

```text
201
```

Status:

```text
PASS
```

---

# 23. Login Test

A login operation was tested.

Backend response:

```text
POST /login
```

Observed HTTP result:

```text
200
```

Status:

```text
PASS
```

---

# 24. Profile Test

Authenticated application profile retrieval was tested.

Request:

```text
GET /profile
```

Observed result:

```text
200
```

Status:

```text
PASS
```

---

# 25. Leave Data Test

Application leave-data retrieval was also tested.

Request:

```text
GET /my-leaves
```

Observed result:

```text
200
```

Status:

```text
PASS
```

---

# 26. Local End-to-End Test

The complete local application flow was:

```text
Browser
   ↓
Frontend Container
   ↓
Nginx
   ↓
Backend Container
   ↓
PostgreSQL Container
```

Validated functions included:

```text
Frontend rendering
Backend API
Database connectivity
Registration
Login
Profile
Leave retrieval
Health endpoint
Metrics endpoint
```

Status:

```text
PASS
```

---

# 27. Terraform Formatting Test

Terraform directory:

```text
infra/
```

Command:

```powershell
terraform fmt -recursive
```

Result:

```text
Terraform source formatted successfully
```

Status:

```text
PASS
```

---

# 28. Terraform Initialization Test

For local validation without an AWS backend:

```powershell
terraform init -backend=false
```

Terraform providers initialized successfully.

Status:

```text
PASS
```

---

# 29. Terraform Configuration Validation

Command:

```powershell
terraform validate
```

Observed result:

```text
Success! The configuration is valid.
```

Status:

```text
PASS
```

This confirms Terraform configuration consistency.

It does not prove that AWS resources were provisioned.

---

# 30. Terraform Bootstrap Validation

The separate backend bootstrap configuration was also prepared for validation.

Directory:

```text
infra/bootstrap/
```

Validation concept:

```powershell
terraform -chdir=.\infra\bootstrap init -backend=false
terraform -chdir=.\infra\bootstrap validate
```

Purpose:

```text
Validate S3 remote-state and DynamoDB locking configuration
without provisioning AWS resources.
```

---

# 31. Terraform Plan Limitation

A real Terraform plan for this project requires AWS credentials because the configuration contains AWS data sources and provider operations.

Current AWS authentication status:

```text
No AWS account available
```

Therefore a live AWS plan is not documented as successfully executed.

Status:

```text
AWS REQUIRED
```

---

# 32. Terraform Apply Status

Command that would provision infrastructure:

```text
terraform apply
```

This command was not executed against AWS.

Status:

```text
NOT EXECUTED
```

Reason:

```text
No authorized AWS account
```

---

# 33. AWS Infrastructure Status

The following Terraform resources are defined but not claimed as live:

```text
VPC
Internet Gateway
NAT Gateways
Public Subnets
Private Subnets
Security Groups
Amazon ECR
Amazon EKS
Managed Node Group
Amazon RDS
AWS Secrets Manager
Route 53
IAM Roles
Pod Identity
```

Status:

```text
CONFIGURATION PREPARED
LIVE DEPLOYMENT NOT CLAIMED
```

---

# 34. Application Helm Lint

Command:

```powershell
helm lint .\track-system
```

Observed result:

```text
1 chart(s) linted, 0 chart(s) failed
```

Status:

```text
PASS
```

---

# 35. Application Helm Rendering

Command:

```powershell
helm template track-system .\track-system --namespace track-system
```

The application Kubernetes resources rendered successfully.

Status:

```text
PASS
```

---

# 36. Helm Resources Validated

Rendered application configuration includes:

```text
Backend Deployment
Backend Service
Backend ServiceAccount
Frontend Deployment
Frontend Service
SecretProviderClass
ALB Ingress
```

Status:

```text
PREPARED
```

---

# 37. Database Architecture Validation

The final Helm architecture does not deploy PostgreSQL inside Kubernetes.

Removed from the production application design:

```text
database-deployment.yaml
database-service.yaml
database-pvc.yaml
```

Target production database:

```text
Amazon RDS PostgreSQL
```

Status:

```text
ARCHITECTURE VERIFIED
```

---

# 38. Backend Secret Architecture Validation

The application chart references:

```text
AWS Secrets Manager
EKS Pod Identity
Secrets Store CSI
```

instead of embedding the production database password in the Helm chart.

Status:

```text
CONFIGURATION PREPARED
```

Live Secrets Manager retrieval:

```text
AWS REQUIRED
```

---

# 39. ALB Ingress Validation

The rendered application chart uses:

```yaml
ingressClassName: alb
```

with AWS ALB annotations.

Status:

```text
HELM CONFIGURATION PASS
```

Live ALB creation:

```text
AWS REQUIRED
```

---

# 40. Prometheus Helm Lint

Command:

```powershell
helm lint .\prometheus -f .\monitoring\prometheus-values.yaml
```

Observed result:

```text
1 chart(s) linted, 0 chart(s) failed
```

Status:

```text
PASS
```

---

# 41. Prometheus Helm Rendering

Command:

```powershell
helm template prometheus .\prometheus `
  --namespace monitoring `
  -f .\monitoring\prometheus-values.yaml
```

The manifests rendered successfully.

Status:

```text
PASS
```

---

# 42. Prometheus Backend Target Validation

The rendered Prometheus configuration was searched for:

```text
backend.track-system.svc.cluster.local:8000
```

The target was found.

Status:

```text
PASS
```

---

# 43. Prometheus Job Validation

The rendered configuration contained:

```text
job_name: track-system
```

Status:

```text
PASS
```

This matches the Grafana dashboard health query.

---

# 44. Grafana Helm Lint

Command:

```powershell
helm lint .\grafana -f .\monitoring\grafana-values.yaml
```

Observed result:

```text
1 chart(s) linted, 0 chart(s) failed
```

Status:

```text
PASS
```

---

# 45. Grafana Helm Rendering

Command:

```powershell
helm template grafana .\grafana `
  --namespace monitoring `
  -f .\monitoring\grafana-values.yaml
```

Result:

```text
Rendered successfully
```

Status:

```text
PASS
```

---

# 46. Grafana Datasource Validation

The rendered Grafana configuration contained:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

Status:

```text
PASS
```

---

# 47. Grafana Dashboard JSON Validation

Command:

```powershell
$dashboard = Get-Content ".\grafana_dashboard.json" -Raw | ConvertFrom-Json
$dashboard.title
```

Observed result:

```text
Track System Application Monitoring
```

Status:

```text
PASS
```

---

# 48. Grafana Application Health Query

Validated dashboard expression:

```promql
up{job="track-system"}
```

Status:

```text
PASS
```

---

# 49. Grafana CPU Query

Validated expression:

```promql
sum(rate(container_cpu_usage_seconds_total{container=~".*(backend|frontend).*"}[5m])) by (container)
```

Status:

```text
PASS
```

---

# 50. Grafana Memory Query

Validated expression:

```promql
sum(container_memory_working_set_bytes{container=~".*(backend|frontend).*"}) by (container)
```

Status:

```text
PASS
```

---

# 51. Grafana Database Storage Query

Validated expression:

```promql
kube_persistentvolumeclaim_resource_requests_storage_bytes{persistentvolumeclaim="db-pvc"}
```

Status:

```text
PASS - QUERY PRESENT
```

Architecture note:

```text
The production application uses Amazon RDS
instead of an in-cluster PostgreSQL PVC.
```

The query remains in the supplied dashboard for assignment compatibility.

---

# 52. Temporary Helm Render Files

During testing the following temporary files were generated:

```text
monitoring/rendered-prometheus.yaml
monitoring/rendered-grafana.yaml
```

They were used to inspect the generated configuration.

After validation they were deleted.

Status:

```text
CLEANUP PASS
```

---

# 53. GitHub Actions Application Pipeline

The application workflow was executed through GitHub Actions.

Workflow:

```text
Track System Application Pipeline
```

Observed overall status:

```text
SUCCESS
```

---

# 54. Application CI Validation Job

Observed job:

```text
Validate Application
```

Result:

```text
PASS
```

The job validates:

```text
npm dependencies
Frontend production build
Backend syntax
Helm chart
Rendered Kubernetes manifests
```

---

# 55. GitHub Actions Docker Build Job

Observed job:

```text
Build Docker Images
```

Result:

```text
PASS
```

This provides independent CI evidence that both Dockerfiles build successfully on a GitHub-hosted runner.

---

# 56. GitHub Actions AWS Deployment Job

Application workflow AWS job:

```text
Push to ECR and Deploy to EKS
```

Observed result:

```text
SKIPPED
```

This was intentional because:

```text
ENABLE_AWS_DEPLOYMENT=false
```

Status:

```text
EXPECTED BEHAVIOR
```

---

# 57. Why the AWS Job Being Skipped Is Correct

The deployment workflow contains AWS operations such as:

```text
AWS authentication
ECR login
Docker push
EKS authentication
Helm deployment
```

Running these without a valid AWS environment would produce an authentication failure.

The project therefore deliberately skips them.

This is not represented as a deployment success.

---

# 58. GitHub Actions Terraform Workflow

The Terraform workflow contains two logical stages:

```text
Terraform Validation
AWS Terraform Operations
```

The validation stage is designed to run independently of AWS credentials.

AWS plan/apply/destroy are protected by:

```text
ENABLE_AWS_DEPLOYMENT
```

---

# 59. CI/CD Validation Principle

The project follows this validation model:

```text
No AWS Account
      |
      v
CI checks continue
      |
      +--> Application checks
      +--> Docker builds
      +--> Terraform validation
      +--> Helm validation
      |
      v
AWS jobs skipped
```

This allows meaningful CI testing without pretending that cloud deployment has occurred.

---

# 60. Git Repository Validation

After each completed stage, project configuration was committed to Git.

Main repository branch:

```text
main
```

Remote repository:

```text
semonbenyamen/Graduation-DevOps-Project
```

---

# 61. Git Working Tree Check

Useful final command:

```powershell
git status
```

Target result before submission:

```text
On branch main
Your branch is up to date with 'origin/main'.

nothing to commit, working tree clean
```

---

# 62. Required Live AWS Tests

The following tests remain dependent on a real AWS environment.

## Terraform

```text
terraform plan against AWS
terraform apply
AWS resource verification
```

## ECR

```text
Frontend image push
Backend image push
Image SHA tag verification
```

## EKS

```text
kubectl get nodes
kubectl get pods
kubectl get svc
kubectl get ingress
```

## RDS

```text
Backend → RDS connectivity
Database authentication
```

## ALB

```text
ALB provisioning
Public application URL
Routing / → frontend
Routing /api → backend
```

## Secrets Manager

```text
Backend Pod Identity authentication
Secret retrieval
CSI volume mount
Kubernetes secret synchronization
```

## Monitoring

```text
Prometheus target UP
Grafana live dashboard
CPU panel
Memory panel
Live health panel
```

---

# 63. Commands for Future AWS Evidence

After a real EKS deployment:

```bash
kubectl get nodes
```

Then:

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

Monitoring:

```bash
kubectl get pods -n monitoring
```

---

# 64. Expected Application Pod State

A successful future deployment should show backend and frontend Pods similar to:

```text
NAME                              READY   STATUS
track-system-backend-xxxxx        1/1     Running
track-system-backend-yyyyy        1/1     Running
track-system-frontend-xxxxx       1/1     Running
track-system-frontend-yyyyy       1/1     Running
```

This is an expected future result.

It is not claimed as an observed result in the current environment.

---

# 65. Expected Prometheus Verification

A live Prometheus environment should report:

```text
job="track-system"
```

target:

```text
backend.track-system.svc.cluster.local:8000
```

as:

```text
UP
```

Again, this requires a running EKS cluster.

---

# 66. Expected Grafana Verification

A live Grafana dashboard should display:

```text
Track System Application Monitoring
```

with panels for:

```text
Application Health
CPU
Memory
Database Storage Requirement
```

Live dashboard execution remains:

```text
AWS REQUIRED
```

---

# 67. Testing Evidence Categories

Project evidence should be grouped into:

```text
01 - Docker
02 - Local Application
03 - Terraform
04 - Helm
05 - GitHub Actions
06 - Monitoring
07 - AWS Live Evidence
```

The last category should only contain evidence if a real AWS environment becomes available.

---

# 68. Recommended Screenshot Evidence

Useful screenshots already produced or expected from the validated stages include:

```text
Backend Docker Build
Frontend Docker Build
Docker Images
Backend Health Endpoint
Backend Metrics Endpoint
Frontend Application
Local End-to-End Application
Terraform Validate
Helm Lint
GitHub Actions Application Success
GitHub Actions Terraform Validation
Prometheus Helm Validation
Grafana Helm Validation
```

---

# 69. Test Evidence Integrity

Screenshots should demonstrate actual command output.

A screenshot of:

```text
terraform validate
```

should be labeled as:

```text
Terraform Configuration Validation
```

not:

```text
AWS Infrastructure Deployment
```

Likewise:

```text
helm template
```

proves that manifests can be generated.

It does not prove that EKS Pods are running.

---

# 70. Current Project Validation Coverage

The project has successfully validated the following chain:

```text
Source Code
    |
    v
npm Dependencies
    |
    v
Frontend Build
    |
    v
Docker Images
    |
    v
Local Application
    |
    v
Terraform Configuration
    |
    v
Helm Templates
    |
    v
Monitoring Configuration
    |
    v
GitHub Actions CI
```

---

# 71. What Has Not Been Faked

The project does not claim successful creation of:

```text
EKS Cluster
RDS Instance
ECR Repositories
AWS ALB
Route 53 Hosted Zone
Live Grafana Dashboard
```

because these require an AWS account and were not executed.

This keeps the technical documentation reproducible and accurate.

---

# 72. Final Validation Matrix

| Component | Local | CI | AWS |
|---|---:|---:|---:|
| Frontend Build | PASS | PASS | N/A |
| Backend Check | PASS | PASS | N/A |
| Backend Docker | PASS | PASS | Push Pending |
| Frontend Docker | PASS | PASS | Push Pending |
| Full Application | PASS | — | Deployment Pending |
| PostgreSQL | PASS locally | — | RDS Pending |
| Terraform | PASS Validate | PASS Validate | Apply Pending |
| EKS Helm | PASS Lint/Template | PASS | Deploy Pending |
| Secrets Integration | Template PASS | PASS | Runtime Pending |
| ALB Ingress | Template PASS | PASS | Provision Pending |
| Prometheus | PASS Lint/Template | — | Runtime Pending |
| Grafana | PASS Lint/Template | — | Runtime Pending |
| Dashboard | JSON PASS | — | Live Data Pending |

---

# 73. Testing Conclusion

The project has completed extensive local and CI validation without requiring unauthorized AWS infrastructure.

The validated areas include:

```text
Application
Docker
Terraform
Helm
Kubernetes manifests
Prometheus
Grafana
GitHub Actions
```

AWS-dependent deployment has been deliberately separated from local validation.

Therefore the project currently represents:

```text
Development Configuration        COMPLETE
Local Validation                 COMPLETE
CI Validation                    COMPLETE
AWS Deployment Configuration     PREPARED
Live AWS Execution               AWS ACCOUNT REQUIRED
```

This validation approach provides clear evidence of completed work while maintaining accurate documentation of the remaining cloud-dependent execution.