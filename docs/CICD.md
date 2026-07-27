# CI/CD Documentation

## 1. Overview

GitHub Actions is used as the Continuous Integration and Continuous Deployment platform for the Track System DevOps project.

The project contains two independent workflows:

```text
.github/workflows/
├── terraform.yml
└── app-deploy.yml
```

The workflows separate:

```text
Infrastructure Lifecycle
```

from:

```text
Application Build and Deployment
```

This separation makes the automation easier to understand, troubleshoot, and maintain.

---

# 2. CI/CD Architecture

```text
                     GitHub Repository
                            |
             +--------------+--------------+
             |                             |
             v                             v
     Terraform Pipeline             Application Pipeline
             |                             |
             v                             v
      Terraform Validate             Application Validate
             |                             |
             v                             v
       Terraform Plan                  Docker Build
             |                             |
             v                             v
       Plan Artifact                    Amazon ECR
             |                             |
             v                             v
      Terraform Apply                 Amazon EKS
                                           |
                                           v
                                      Helm Upgrade
```

---

# 3. Workflow Files

Infrastructure workflow:

```text
.github/workflows/terraform.yml
```

Application workflow:

```text
.github/workflows/app-deploy.yml
```

---

# 4. Repository Branch

The active GitHub repository branch is:

```text
main
```

The assignment documentation refers to:

```text
master
```

The workflow files were aligned with the actual repository default branch:

```text
main
```

This is an implementation adaptation only.

The CI/CD lifecycle itself remains equivalent to the required workflow.

---

# 5. AWS Deployment Safety Flag

The repository contains the GitHub Actions configuration variable:

```text
ENABLE_AWS_DEPLOYMENT
```

Current value:

```text
false
```

This provides two modes.

## Validation Mode

```text
ENABLE_AWS_DEPLOYMENT=false
```

Result:

```text
CI Validation        RUNS
Docker Build         RUNS
Terraform Validate   RUNS
AWS Deployment       SKIPPED
```

## AWS Deployment Mode

```text
ENABLE_AWS_DEPLOYMENT=true
```

Once AWS credentials and infrastructure prerequisites are configured, AWS-dependent jobs are allowed to run.

---

# 6. Why the AWS Safety Flag Exists

The current development environment does not have an authorized AWS account.

The flag prevents GitHub Actions from attempting:

```text
Terraform Apply
ECR Push
EKS Deployment
RDS Provisioning
ALB Creation
```

without valid AWS credentials.

This allows real CI validation to run while keeping AWS-dependent execution intentionally disabled.

---

# 7. Pipeline 1 - Terraform Infrastructure

Workflow:

```text
.github/workflows/terraform.yml
```

Purpose:

```text
Provision and manage AWS infrastructure
```

Target resources include:

```text
VPC
Public Subnets
Private Subnets
Security Groups
Amazon ECR
Amazon EKS
Amazon RDS
AWS Secrets Manager
Route 53
IAM
```

---

# 8. Terraform Workflow Triggers

The Terraform workflow monitors infrastructure-related changes.

The workflow is designed to respond to:

```text
Pull Requests
Pushes to main
Manual execution
```

Infrastructure paths include:

```text
infra/**
.github/workflows/terraform.yml
```

This avoids running the Terraform workflow for unrelated application-only changes.

---

# 9. Manual Terraform Operations

The Terraform workflow defines:

```text
workflow_dispatch
```

with operation options including:

```text
plan
destroy
```

This provides a controlled manual execution path from GitHub Actions.

---

# 10. Terraform Workflow Permissions

The workflow declares permissions required for repository checkout and AWS OIDC authentication.

Conceptually:

```text
contents: read
id-token: write
```

The ID token permission is intended for AWS role-based authentication.

---

# 11. Terraform Workflow Concurrency

The workflow uses a concurrency group for infrastructure operations.

Purpose:

```text
Prevent multiple Terraform infrastructure runs
from modifying the same state simultaneously.
```

Conceptually:

```text
Terraform Run A
        |
        v
Infrastructure State

Terraform Run B
        |
        v
Wait / Do Not Cancel Run A
```

---

# 12. Terraform Validation Job

The first Terraform job is:

```text
Terraform Validate
```

This job is designed to run without an AWS account.

Main stages:

```text
Checkout Repository
        ↓
Setup Terraform
        ↓
terraform fmt -check
        ↓
terraform init -backend=false
        ↓
terraform validate
        ↓
Bootstrap Validation
```

---

# 13. Terraform Setup

Terraform is installed in the GitHub Actions runner before validation.

Project Terraform version:

```text
1.15.8
```

This keeps CI validation aligned with the locally tested Terraform version.

---

# 14. Terraform Format Check

Command:

```bash
terraform fmt -check -recursive
```

Purpose:

```text
Verify that Terraform source files follow
consistent Terraform formatting.
```

The command is read-only in CI.

It does not rewrite the configuration.

---

# 15. Terraform Init for CI Validation

Without AWS credentials, the validation job uses:

```bash
terraform init -backend=false -input=false
```

This initializes required Terraform providers without attempting to connect to the configured S3 backend.

This allows syntax and configuration validation to continue safely.

---

# 16. Terraform Validate

Command:

```bash
terraform validate
```

Purpose:

```text
Validate the Terraform configuration for internal
syntax and configuration consistency.
```

This command successfully runs in the current GitHub Actions CI environment.

---

# 17. Bootstrap Validation

The remote-state bootstrap module is also validated.

Commands:

```bash
terraform -chdir=bootstrap init -backend=false -input=false
terraform -chdir=bootstrap validate
```

This verifies:

```text
infra/bootstrap/
```

without creating the S3 bucket or DynamoDB table.

---

# 18. AWS Terraform Job

The second Terraform job handles AWS operations.

Conceptually:

```text
Configure AWS Credentials
        ↓
Initialize Remote State
        ↓
Terraform Validate
        ↓
Terraform Plan
        ↓
Upload Plan Artifact
        ↓
Terraform Apply
```

Current status:

```text
SKIPPED
```

because:

```text
ENABLE_AWS_DEPLOYMENT=false
```

---

# 19. AWS Authentication

The target workflow uses AWS role-based authentication.

GitHub secret:

```text
AWS_ROLE_ARN
```

The workflow does not intentionally hardcode:

```text
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

inside the repository.

---

# 20. Terraform Remote State Initialization

The target backend configuration uses:

```text
Amazon S3
```

for Terraform state.

Locking requirement:

```text
DynamoDB
```

Relevant GitHub values:

```text
TF_STATE_BUCKET
TF_LOCK_TABLE
AWS_REGION
```

---

# 21. Remote State Initialization Flow

Conceptually:

```text
GitHub Actions
       |
       v
terraform init
       |
       +----> S3 State Bucket
       |
       +----> DynamoDB Lock Table
```

The workflow supplies backend configuration dynamically.

---

# 22. Terraform Plan

The target AWS workflow runs:

```bash
terraform plan -input=false -out=tfplan
```

The plan represents the proposed infrastructure changes before they are applied.

It does not create infrastructure by itself.

---

# 23. Human-Readable Plan

The binary plan can also be converted to text.

Example:

```bash
terraform show -no-color tfplan > tfplan.txt
```

This allows easier review of the planned infrastructure.

---

# 24. Terraform Plan Artifact

GitHub Actions stores the Terraform plan as a workflow artifact.

Files include:

```text
tfplan
tfplan.txt
```

This provides evidence of the infrastructure planning stage and allows the plan output to be reviewed after the workflow completes.

---

# 25. Terraform Apply

The target workflow contains:

```bash
terraform apply -input=false -auto-approve tfplan
```

The apply stage is retained because it is part of the target infrastructure lifecycle.

Current project execution does not run this stage because AWS deployment is disabled.

---

# 26. Terraform Destroy

A manual cleanup operation is also defined.

Equivalent command:

```bash
terraform destroy -input=false -auto-approve
```

Purpose:

```text
Remove provisioned AWS test infrastructure
after testing is complete.
```

Destroy must only be executed against an authorized AWS environment.

---

# 27. Terraform Pipeline Summary

```text
Infrastructure Change
        |
        v
GitHub Actions
        |
        v
Terraform Format Check
        |
        v
Terraform Validate
        |
        v
Terraform Plan
        |
        v
Plan Artifact
        |
        v
Terraform Apply
```

Manual cleanup:

```text
GitHub Actions
        |
        v
workflow_dispatch
        |
        v
destroy
        |
        v
terraform destroy
```

---

# 28. Pipeline 2 - Application Build and Deployment

Workflow:

```text
.github/workflows/app-deploy.yml
```

Purpose:

```text
Validate application
Build application
Build Docker images
Push images to ECR
Deploy updated containers to EKS
```

---

# 29. Application Workflow Triggers

The application workflow reacts to changes under:

```text
backend/**
frontend/**
track-system/**
.github/workflows/app-deploy.yml
```

It supports:

```text
Pull Requests
Pushes to main
Manual execution
```

---

# 30. Application Pipeline Architecture

```text
Source Code Change
       |
       v
Validate Application
       |
       v
Build Docker Images
       |
       v
AWS Authentication
       |
       v
ECR Push
       |
       v
EKS Authentication
       |
       v
Helm Upgrade
       |
       v
Deployment Verification
```

---

# 31. Application Validation Job

The first application job is:

```text
Validate Application
```

It runs without an AWS account.

Stages include:

```text
Checkout
Setup Node.js
Install Backend Dependencies
Install Frontend Dependencies
Build Frontend
Check Backend Syntax
Setup Helm
Helm Lint
Helm Template
Upload Rendered Manifests
```

---

# 32. Node.js Setup

The workflow uses:

```text
Node.js 20
```

for application validation.

npm caching is configured using:

```text
backend/package-lock.json
frontend/package-lock.json
```

This can reduce repeated dependency download work between CI runs.

---

# 33. Backend Dependency Installation

Command:

```bash
cd backend
npm ci
```

The lock file provides reproducible package installation.

---

# 34. Frontend Dependency Installation

Command:

```bash
cd frontend
npm ci
```

This validates that the frontend dependency lock file can be installed successfully in a clean CI runner.

---

# 35. Frontend Production Build

Command:

```bash
npm run build
```

This runs the Vite production build.

The same build has also been verified locally.

---

# 36. Backend Syntax Check

The backend is checked using:

```bash
node --check app.js
```

A successful command returns without a syntax error.

This check was also completed locally.

---

# 37. Helm Validation in CI

The application chart is checked using:

```bash
helm lint ./track-system
```

This verifies the Helm chart before Docker deployment stages continue.

---

# 38. Helm Template Validation

The workflow also renders Kubernetes manifests.

Command:

```bash
helm template track-system ./track-system \
  --namespace track-system
```

The rendered output is saved to:

```text
rendered-manifests.yaml
```

---

# 39. Kubernetes Manifest Artifact

The rendered Helm manifests are uploaded as a GitHub Actions artifact.

Purpose:

```text
Provide evidence of rendered Kubernetes resources
and make the generated YAML available for inspection.
```

---

# 40. Docker Build Job

The second application job is:

```text
Build Docker Images
```

It depends on successful application validation.

Flow:

```text
Validate Application
        |
        PASS
        |
        v
Build Docker Images
```

---

# 41. Git Commit SHA

The workflow uses:

```text
GITHUB_SHA
```

as the image version.

Example:

```text
IMAGE_TAG=<git-commit-sha>
```

This creates a direct relationship between an application image and the exact Git commit that produced it.

---

# 42. Backend Docker Build

Conceptual command:

```bash
docker build \
  -t track-system-backend:${IMAGE_TAG} \
  ./backend
```

The backend image is produced using the repository Dockerfile.

---

# 43. Frontend Docker Build

Conceptual command:

```bash
docker build \
  -t track-system-frontend:${IMAGE_TAG} \
  ./frontend
```

This validates the complete multi-stage frontend Docker build inside GitHub Actions.

---

# 44. Docker Image Verification

The workflow runs:

```bash
docker images
```

after building both images.

This provides CI output confirming that both Docker images were generated.

---

# 45. Application AWS Deploy Job

The third application job is:

```text
Push to ECR and Deploy to EKS
```

This job contains the cloud deployment stages.

It only runs when AWS deployment is explicitly enabled and the workflow conditions are met.

Current status:

```text
SKIPPED
```

---

# 46. ECR Authentication

The target deployment pipeline authenticates with Amazon Elastic Container Registry.

Conceptual flow:

```text
GitHub Actions
      |
      v
AWS Authentication
      |
      v
Amazon ECR Login
```

---

# 47. Backend ECR Image

The backend image is tagged using the ECR registry and Git SHA.

Conceptually:

```text
<ECR-REGISTRY>/track-system-backend:<git-sha>
```

The image is then pushed to Amazon ECR.

---

# 48. Frontend ECR Image

The frontend follows the same pattern.

Conceptually:

```text
<ECR-REGISTRY>/track-system-frontend:<git-sha>
```

---

# 49. Why Git SHA Tags Are Used

Using the Git SHA provides:

```text
Traceability
Repeatability
Deployment identification
Rollback reference
```

Example:

```text
Git Commit
   |
   v
a8f1234...
   |
   v
Docker Image Tag
   |
   v
EKS Deployment
```

A deployment can therefore be linked back to the source revision that produced it.

---

# 50. EKS Authentication

After pushing images, the workflow configures Kubernetes access using the EKS cluster.

Conceptual command:

```bash
aws eks update-kubeconfig \
  --region <region> \
  --name track-system-dev-eks
```

This allows:

```text
kubectl
Helm
```

inside the GitHub Actions runner to communicate with the EKS cluster.

---

# 51. Helm Deployment

The application is deployed using:

```text
helm upgrade --install
```

Target release:

```text
track-system
```

Target namespace:

```text
track-system
```

---

# 52. Dynamic Helm Values

The pipeline overrides Helm values at deployment time.

Examples include:

```text
backend.image.repository
backend.image.tag
frontend.image.repository
frontend.image.tag
aws.region
aws.rdsEndpoint
aws.databaseSecretArn
```

This keeps environment-specific AWS values outside the static application chart.

---

# 53. Rolling Update Trigger

The Helm deployment receives a new image tag:

```text
<git-sha>
```

for each new application version.

Conceptually:

```text
Old Git SHA
    |
    v
Running Pods

New Commit
    |
    v
New Git SHA
    |
    v
Helm Upgrade
    |
    v
New Pods
```

This triggers the intended Kubernetes deployment rollout.

---

# 54. Deployment Wait

The target Helm command includes:

```text
--wait
```

and a timeout.

This means the pipeline waits for supported Kubernetes resources to become ready before the Helm command returns successfully.

---

# 55. Kubernetes Pod Verification

After deployment, the workflow checks:

```bash
kubectl get pods -n track-system
```

This is intended to verify that the application Pods are running.

---

# 56. Kubernetes Service Verification

The pipeline also checks:

```bash
kubectl get services -n track-system
```

Expected application services:

```text
frontend
backend
```

---

# 57. Ingress Verification

Command:

```bash
kubectl get ingress -n track-system
```

This is intended to verify the application Ingress and the ALB address generated by the AWS Load Balancer Controller.

---

# 58. Required GitHub Variable

Repository variable:

```text
ENABLE_AWS_DEPLOYMENT
```

Current value:

```text
false
```

This value is intentionally non-secret.

---

# 59. Required AWS Secrets

Before cloud deployment is enabled, GitHub must contain valid deployment secrets.

Infrastructure workflow:

```text
AWS_ROLE_ARN
TF_STATE_BUCKET
TF_LOCK_TABLE
```

Application workflow:

```text
AWS_ROLE_ARN
RDS_ENDPOINT
DATABASE_SECRET_ARN
```

These values must come from the actual AWS environment.

---

# 60. No Hardcoded AWS Credentials

The repository should not contain values such as:

```text
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

inside source-controlled workflow code.

The target CI/CD model uses AWS role authentication.

---

# 61. Current GitHub Actions Validation Results

The application workflow has successfully completed its non-AWS stages.

Observed result:

```text
Track System Application Pipeline
        |
        ├── Validate Application        PASS
        |
        ├── Build Docker Images         PASS
        |
        └── Push ECR / Deploy EKS       SKIPPED
```

The AWS job was intentionally skipped.

---

# 62. Terraform GitHub Actions Validation

The Terraform workflow has also been configured for safe CI validation.

Observed validation mode:

```text
Terraform Validate
        |
        PASS

AWS Terraform Operations
        |
        SKIPPED
```

This prevents false claims that AWS resources were provisioned.

---

# 63. Difference Between CI and CD Status

The current project has verified:

```text
Continuous Integration
```

through actual GitHub Actions execution.

Examples:

```text
Application validation
Frontend build
Backend syntax validation
Helm validation
Docker builds
Terraform validation
```

The AWS deployment stages are fully defined but cannot be verified without AWS credentials.

Therefore:

```text
CI                    VERIFIED
AWS CD CONFIGURATION  PREPARED
LIVE AWS CD            NOT EXECUTED
```

---

# 64. Why This Distinction Matters

A successful:

```text
terraform validate
```

does not mean:

```text
Amazon EKS exists
```

Similarly a successful:

```text
Docker Build
```

does not mean:

```text
Image was pushed to ECR
```

The project documentation intentionally distinguishes:

```text
Validated
```

from:

```text
Provisioned / Deployed
```

to keep technical evidence accurate.

---

# 65. Current Safe Pipeline Behavior

With:

```text
ENABLE_AWS_DEPLOYMENT=false
```

the workflow behaves as follows:

```text
Push to GitHub
       |
       +------> Application Validation    PASS
       |
       +------> Docker Build              PASS
       |
       +------> Terraform Validate        PASS
       |
       +------> AWS Infrastructure        SKIP
       |
       +------> ECR Push                  SKIP
       |
       +------> EKS Deployment            SKIP
```

---

# 66. Production Pipeline Behavior

After a valid AWS environment is available:

```text
ENABLE_AWS_DEPLOYMENT=true
```

The target workflow becomes:

```text
Git Push
   |
   v
CI Validation
   |
   v
Docker Build
   |
   v
AWS Authentication
   |
   v
ECR Push
   |
   v
EKS Authentication
   |
   v
Helm Upgrade
   |
   v
Application Verification
```

---

# 67. Infrastructure Deployment Flow

Target production infrastructure pipeline:

```text
Infrastructure Change
        |
        v
Terraform Validate
        |
        v
Terraform Plan
        |
        v
Review Artifact
        |
        v
Terraform Apply
        |
        v
AWS Infrastructure
```

---

# 68. Application Deployment Flow

Target production application pipeline:

```text
Application Change
        |
        v
Application Checks
        |
        v
Docker Images
        |
        v
Amazon ECR
        |
        v
Amazon EKS
        |
        v
Helm Upgrade
```

---

# 69. Pipeline Troubleshooting

If application validation fails, review:

```text
npm ci
npm run build
node --check
helm lint
helm template
```

If Docker build fails, inspect:

```text
Dockerfile
package-lock.json
npm dependencies
Docker build logs
```

If ECR deployment fails, inspect:

```text
AWS authentication
IAM permissions
ECR repository names
AWS region
```

If EKS deployment fails, inspect:

```text
aws eks update-kubeconfig
kubectl access
Helm values
Pod logs
Ingress status
```

---

# 70. GitHub Actions Evidence

Useful CI/CD evidence includes screenshots of:

```text
Application Pipeline → Success
Terraform Validation → Success
Docker Build → Success
AWS Jobs → Intentionally Skipped
```

These screenshots can be referenced by the project testing and screenshots documentation.

---

# 71. Assignment Requirement Mapping

## Terraform Lifecycle

Required:

```text
terraform init
terraform fmt -check
terraform validate
terraform plan
plan artifact
terraform apply
manual terraform destroy
```

Implemented in:

```text
.github/workflows/terraform.yml
```

---

## Application Build

Required:

```text
Lint / checks
AWS authentication
ECR authentication
Docker build
Git SHA image tags
ECR push
```

Implemented in:

```text
.github/workflows/app-deploy.yml
```

---

## EKS Deployment

Required:

```text
AWS / EKS authentication
Helm Upgrade
Dynamic image tag
Kubernetes rollout
```

Implemented in the application workflow deployment job.

---

# 72. CI/CD Security Practices

The pipeline design includes:

- AWS jobs disabled when no account is available.
- AWS credentials are not hardcoded.
- Repository secrets are used for sensitive infrastructure values.
- AWS role-based authentication is prepared.
- Git SHA tags provide immutable deployment references.
- Terraform plan is created before apply.
- Infrastructure destroy is manual.
- Application validation occurs before deployment.
- Docker build occurs only after validation succeeds.

---

# 73. CI/CD Documentation Summary

The project implements two separate GitHub Actions workflows.

```text
Terraform Workflow
        |
        v
Infrastructure Lifecycle
```

and:

```text
Application Workflow
        |
        v
Build → ECR → EKS → Helm
```

The non-AWS CI stages have been successfully executed in GitHub Actions.

AWS-dependent deployment logic is defined and protected by the deployment flag until a valid AWS environment becomes available.