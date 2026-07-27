# Track System - DevOps Graduation Project

## Overview

This repository contains the DevOps implementation for the **Track System App (v2)** developed as part of the Advanced DevOps Bootcamp graduation project.

The project demonstrates a complete DevOps workflow covering:

- Application containerization using Docker
- Infrastructure as Code using Terraform
- AWS networking and managed services
- Kubernetes deployment using Amazon EKS and Helm
- Continuous Integration and Continuous Deployment using GitHub Actions
- Secure secret management using AWS Secrets Manager
- Application monitoring using Prometheus and Grafana

The application consists of:

- **Frontend:** React application served using Nginx
- **Backend:** Node.js / Express API
- **Database:** PostgreSQL
- **Target Cloud Platform:** Amazon Web Services (AWS)

---

# Architecture

The target production architecture is:

```mermaid
flowchart TD

    User[Internet User]
    Route53[Amazon Route 53]
    ALB[Application Load Balancer]

    subgraph AWS["AWS Cloud"]

        subgraph VPC["Custom VPC - 10.0.0.0/16"]

            subgraph Public["Public Subnets"]
                ALB
                NAT[NAT Gateways]
            end

            subgraph Private["Private Subnets"]
                EKS[Amazon EKS Cluster]
                RDS[(Amazon RDS PostgreSQL)]
            end

        end

        ECR[Amazon ECR]
        Secrets[AWS Secrets Manager]

    end

    GitHub[GitHub Actions]

    User --> Route53
    Route53 --> ALB
    ALB --> EKS

    GitHub --> ECR
    GitHub --> EKS

    ECR --> EKS

    EKS --> RDS
    Secrets --> EKS
```

The infrastructure is designed so that:

- The Application Load Balancer is deployed through public subnets.
- EKS worker nodes run inside private subnets.
- Amazon RDS PostgreSQL runs inside private subnets.
- PostgreSQL port `5432` is restricted to EKS worker-node traffic.
- Application images are stored in Amazon ECR.
- Database credentials are stored in AWS Secrets Manager.
- Route 53 provides DNS mapping to the application load balancer.

---

# Technology Stack

| Area | Technology |
|---|---|
| Frontend | React, Vite, Nginx |
| Backend | Node.js, Express |
| Database | PostgreSQL |
| Containers | Docker |
| Infrastructure as Code | Terraform |
| Cloud Platform | AWS |
| Container Registry | Amazon ECR |
| Kubernetes | Amazon EKS |
| Package / Deployment Manager | Helm |
| CI/CD | GitHub Actions |
| Secrets | AWS Secrets Manager |
| DNS | Amazon Route 53 |
| Load Balancing | AWS Application Load Balancer |
| Monitoring | Prometheus |
| Visualization | Grafana |

---

# Repository Structure

```text
.
├── .github/
│   └── workflows/
│       ├── terraform.yml
│       └── app-deploy.yml
│
├── backend/
│   ├── Dockerfile
│   ├── .dockerignore
│   ├── package.json
│   └── ...
│
├── frontend/
│   ├── Dockerfile
│   ├── .dockerignore
│   ├── nginx.conf
│   ├── package.json
│   └── ...
│
├── infra/
│   ├── bootstrap/
│   ├── policies/
│   ├── provider.tf
│   ├── variables.tf
│   ├── terraform.tfvars
│   ├── vpc.tf
│   ├── vpc-endpoints.tf
│   ├── security-groups.tf
│   ├── ecr.tf
│   ├── secrets.tf
│   ├── rds.tf
│   ├── iam.tf
│   ├── eks.tf
│   ├── pod-identity.tf
│   ├── load-balancer-controller.tf
│   ├── route53.tf
│   └── outputs.tf
│
├── track-system/
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│
├── monitoring/
│   ├── prometheus-values.yaml
│   └── grafana-values.yaml
│
├── prometheus/
├── grafana/
│
├── grafana_dashboard.json
├── .gitignore
└── README.md
```

---

# Prerequisites

The following tools are required to work with this project.

## Local Development

- Git
- Node.js 20+
- npm
- Docker Desktop
- Terraform
- Helm
- AWS CLI

Versions used during local validation:

```text
Terraform: 1.15.8
Helm:      4.2.2
AWS CLI:   2.36.8
Node.js:   20+
```

An AWS account and valid AWS credentials are required for actual cloud provisioning and deployment.

---

# Dockerization

## Frontend

The frontend uses a multi-stage Docker build.

### Build Stage

A Node.js Alpine image is used to:

1. Install frontend dependencies.
2. Build the React/Vite production application.

### Production Stage

A lightweight Nginx image:

1. Receives the compiled frontend files.
2. Serves the application on port `80`.
3. Proxies `/api` requests to the backend service.

Build the frontend image:

```bash
docker build -t track-system-frontend:local ./frontend
```

---

## Backend

The backend uses a lightweight Node.js Alpine image.

Production dependencies are installed using:

```bash
npm ci --omit=dev
```

The backend:

- Runs as the non-root `node` user.
- Exposes port `8000`.
- Connects to PostgreSQL using environment variables.

Build the backend:

```bash
docker build -t track-system-backend:local ./backend
```

---

# Local Docker Validation

A dedicated Docker network can be created using:

```bash
docker network create track-system-network
```

Start PostgreSQL:

```bash
docker run -d \
  --name postgres-db \
  --network track-system-network \
  -e POSTGRES_DB=LeaveTrackDB \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=password \
  postgres:15-alpine
```

Start the backend:

```bash
docker run -d \
  --name backend \
  --network track-system-network \
  -p 8000:8000 \
  -e DB_HOST=postgres-db \
  -e DB_PORT=5432 \
  -e DB_NAME=LeaveTrackDB \
  -e DB_USER=postgres \
  -e DB_PASSWORD=password \
  -e JWT_SECRET=local-dev-jwt-secret \
  track-system-backend:local
```

Start the frontend:

```bash
docker run -d \
  --name frontend \
  --network track-system-network \
  -p 8080:80 \
  track-system-frontend:local
```

Access the application locally:

```text
http://localhost:8080
```

Backend health endpoint:

```text
http://localhost:8000/health
```

Prometheus metrics endpoint:

```text
http://localhost:8000/metrics
```

---

# Terraform Infrastructure

Terraform provisions the target AWS infrastructure.

The infrastructure contains:

- Custom VPC
- Two public subnets
- Two private subnets
- Internet Gateway
- NAT Gateways
- Public and private route tables
- Security Groups
- Amazon ECR repositories
- Amazon EKS cluster
- EKS managed node group
- Amazon RDS PostgreSQL
- AWS Secrets Manager
- EKS Pod Identity
- AWS Load Balancer Controller IAM configuration
- Route 53 configuration

---

# Network Design

The VPC CIDR is:

```text
10.0.0.0/16
```

Public subnets:

```text
10.0.1.0/24
10.0.2.0/24
```

Private subnets:

```text
10.0.11.0/24
10.0.12.0/24
```

The subnets are distributed across multiple Availability Zones.

---

# Security Groups

Separate security groups are configured for:

- EKS Control Plane
- EKS Worker Nodes
- Amazon RDS
- EKS Auth VPC Endpoint

PostgreSQL traffic uses:

```text
TCP 5432
```

The RDS security group only permits PostgreSQL access from the EKS worker-node security group.

The AWS Load Balancer Controller webhook uses:

```text
TCP 9443
```

between the EKS control plane and worker nodes.

---

# Terraform Variables

Important variables include:

| Variable | Description | Example |
|---|---|---|
| `aws_region` | AWS deployment region | `eu-central-1` |
| `project_name` | Project resource prefix | `track-system` |
| `environment` | Environment | `dev` |
| `vpc_cidr` | VPC address range | `10.0.0.0/16` |
| `db_name` | PostgreSQL database | `LeaveTrackDB` |
| `db_username` | PostgreSQL master username | `trackadmin` |
| `db_instance_class` | RDS instance type | `db.t3.micro` |
| `eks_node_instance_type` | EKS worker instance type | `t3.medium` |
| `eks_desired_nodes` | Desired worker nodes | `2` |
| `enable_route53` | Enables Route 53 resources | `false` |

Sensitive passwords are not stored in `terraform.tfvars`.

---

# Terraform Validation

Initialize Terraform:

```bash
cd infra
terraform init
```

Format configuration:

```bash
terraform fmt -recursive
```

Validate configuration:

```bash
terraform validate
```

Expected result:

```text
Success! The configuration is valid.
```

---

# Terraform Remote State

The project contains a Terraform bootstrap configuration under:

```text
infra/bootstrap/
```

It is designed to create:

- An encrypted S3 bucket for remote Terraform state
- S3 versioning
- S3 public-access blocking
- A DynamoDB state-locking table

The DynamoDB table uses:

```text
LockID
```

as its partition key.

Remote infrastructure operations require a valid AWS account.

---

# Terraform Plan

After AWS authentication and remote-state initialization:

```bash
terraform plan -out=tfplan
```

The plan provides a dry-run preview before infrastructure changes are applied.

> Terraform `apply` is intentionally not required for local validation. Actual AWS resource creation must only be performed using an authorized AWS account.

---

# Kubernetes and Helm

The application Helm chart is located at:

```text
track-system/
```

The chart deploys:

- Frontend Deployment
- Frontend Service
- Backend Deployment
- Backend Service
- Backend ServiceAccount
- SecretProviderClass
- AWS ALB Ingress

PostgreSQL is **not deployed inside Kubernetes**.

Production database connectivity is designed to use Amazon RDS PostgreSQL.

Validate the Helm chart:

```bash
helm lint ./track-system
```

Render manifests locally:

```bash
helm template track-system ./track-system --namespace track-system
```

Expected lint result:

```text
1 chart(s) linted, 0 chart(s) failed
```

---

# AWS Secrets Manager

Database credentials are generated and stored in AWS Secrets Manager.

The backend is designed to retrieve:

- Database username
- Database password
- Database name
- Database port
- JWT secret

EKS Pod Identity is used to provide the backend Kubernetes ServiceAccount with access to the required AWS secret.

The Kubernetes service account is:

```text
track-system-backend
```

Secrets are made available to the backend through the AWS Secrets Store CSI integration.

---

# Application Load Balancer

The Kubernetes Ingress uses:

```yaml
ingressClassName: alb
```

Important ALB configuration includes:

```text
internet-facing
target-type: ip
HTTP port: 80
```

Traffic flow:

```text
Internet
   ↓
Route 53
   ↓
Application Load Balancer
   ↓
Amazon EKS
   ├── Frontend
   └── Backend
```

---

# CI/CD with GitHub Actions

Two independent GitHub Actions pipelines are configured.

## Pipeline 1 - Terraform Infrastructure

File:

```text
.github/workflows/terraform.yml
```

Workflow stages:

```text
Checkout
   ↓
Terraform Setup
   ↓
terraform fmt -check
   ↓
terraform init
   ↓
terraform validate
   ↓
terraform plan
   ↓
Plan Artifact
   ↓
Terraform Apply
```

A manual Terraform destroy operation is also defined.

AWS operations are protected by:

```text
ENABLE_AWS_DEPLOYMENT
```

When:

```text
ENABLE_AWS_DEPLOYMENT=false
```

AWS-dependent jobs are intentionally skipped.

This allows Terraform validation to run safely without provisioning AWS resources.

---

## Pipeline 2 - Application Deployment

File:

```text
.github/workflows/app-deploy.yml
```

Workflow stages:

```text
Application Validation
        ↓
Frontend Build
        ↓
Backend Syntax Check
        ↓
Helm Validation
        ↓
Docker Build
        ↓
AWS Authentication
        ↓
ECR Push
        ↓
EKS Authentication
        ↓
Helm Upgrade
```

Docker images use the Git commit SHA as the image version.

Example:

```text
track-system-backend:<git-sha>
track-system-frontend:<git-sha>
```

This allows every deployment to be associated with a specific source-code revision.

---

# GitHub Actions Without AWS

The CI portions of the workflows can run without AWS credentials.

Current safe validation flow:

```text
Application Pipeline
├── Validate Application       PASS
├── Build Docker Images        PASS
└── ECR / EKS Deployment      SKIPPED
```

Terraform:

```text
Terraform Pipeline
├── Terraform Validate         PASS
└── AWS Operations             SKIPPED
```

AWS deployment is enabled only when the required AWS account, IAM role, and repository secrets are configured.

---

# GitHub Repository Variables

Repository variable:

```text
ENABLE_AWS_DEPLOYMENT
```

For validation-only operation:

```text
false
```

For real AWS deployment:

```text
true
```

---

# GitHub Secrets Required for AWS Deployment

The following values must be configured before enabling AWS deployment:

```text
AWS_ROLE_ARN
TF_STATE_BUCKET
TF_LOCK_TABLE
RDS_ENDPOINT
DATABASE_SECRET_ARN
```

No AWS credentials or sensitive passwords should be committed to the repository.

---

# Prometheus Monitoring

Prometheus configuration:

```text
monitoring/prometheus-values.yaml
```

Prometheus is intended to run inside:

```text
monitoring
```

namespace.

The backend exposes metrics at:

```text
/metrics
```

Prometheus scrapes:

```text
backend.track-system.svc.cluster.local:8000
```

using the job:

```text
track-system
```

The configuration was validated using:

```bash
helm lint ./prometheus -f ./monitoring/prometheus-values.yaml
```

Expected:

```text
1 chart(s) linted, 0 chart(s) failed
```

---

# Grafana Monitoring

Grafana configuration:

```text
monitoring/grafana-values.yaml
```

Grafana uses Prometheus as its default datasource.

Prometheus URL:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

The supplied dashboard file is located at:

```text
grafana_dashboard.json
```

Dashboard title:

```text
Track System Application Monitoring
```

---

# Grafana Dashboard Metrics

The dashboard contains the required application-health query:

```promql
up{job="track-system"}
```

CPU:

```promql
sum(rate(container_cpu_usage_seconds_total{container=~".*(backend|frontend).*"}[5m])) by (container)
```

Memory:

```promql
sum(container_memory_working_set_bytes{container=~".*(backend|frontend).*"}) by (container)
```

Database storage:

```promql
kube_persistentvolumeclaim_resource_requests_storage_bytes{persistentvolumeclaim="db-pvc"}
```

> The supplied dashboard uses the `db-pvc` metric, while the production architecture uses Amazon RDS PostgreSQL. The original dashboard requirement is retained for assignment compatibility.

---

# Monitoring Validation

Prometheus:

```bash
helm lint ./prometheus -f ./monitoring/prometheus-values.yaml
```

Grafana:

```bash
helm lint ./grafana -f ./monitoring/grafana-values.yaml
```

Both monitoring charts were successfully rendered locally using `helm template`.

---

# Local Validation Results

The following components have been validated locally:

| Component | Validation | Status |
|---|---|---|
| Backend Docker image | Docker build | PASS |
| Frontend Docker image | Docker build | PASS |
| Full local application | Docker containers | PASS |
| Backend `/health` | HTTP endpoint | PASS |
| Backend `/metrics` | Prometheus endpoint | PASS |
| User registration/login | Application flow | PASS |
| Terraform | `terraform validate` | PASS |
| Application Helm chart | `helm lint` | PASS |
| Prometheus Helm chart | `helm lint` | PASS |
| Grafana Helm chart | `helm lint` | PASS |
| Application CI validation | GitHub Actions | PASS |
| Docker CI build | GitHub Actions | PASS |

AWS-dependent provisioning and deployment require valid AWS credentials.

---

# Security Considerations

The project follows several infrastructure security practices:

- Application containers avoid unnecessary privileges.
- Backend runs using a non-root Node.js user.
- RDS is not publicly accessible.
- RDS is deployed in private subnets.
- EKS worker nodes are deployed in private subnets.
- PostgreSQL access is restricted by security groups.
- Database credentials are stored in AWS Secrets Manager.
- Sensitive values are excluded from Git.
- Terraform state is designed to use encrypted S3 remote storage.
- Public access to the Terraform state bucket is blocked.
- GitHub Actions uses AWS role-based authentication rather than hardcoded AWS credentials.

---

# Deployment Workflow

With a configured AWS account, the intended deployment order is:

```text
1. Configure AWS authentication
          ↓
2. Bootstrap Terraform remote state
          ↓
3. terraform init
          ↓
4. terraform plan
          ↓
5. Provision AWS infrastructure
          ↓
6. Build application Docker images
          ↓
7. Push images to Amazon ECR
          ↓
8. Configure EKS access
          ↓
9. Install AWS Load Balancer Controller
          ↓
10. Deploy application with Helm
          ↓
11. Install Prometheus
          ↓
12. Install Grafana
          ↓
13. Import grafana_dashboard.json
          ↓
14. Validate application and monitoring
```

---

# Current Project Status

Completed and validated:

- Dockerfiles
- Docker local deployment
- Frontend production build
- Backend validation
- Terraform infrastructure definitions
- Terraform validation
- ECR configuration
- EKS configuration
- RDS configuration
- Secrets Manager configuration
- Pod Identity configuration
- Load Balancer Controller IAM configuration
- Route 53 configuration
- Helm application manifests
- Prometheus configuration
- Grafana configuration
- Grafana dashboard
- Terraform CI workflow
- Application CI/CD workflow
- GitHub Actions local/CI validation stages

Cloud-dependent execution requires a valid AWS account before live EKS, RDS, ECR, ALB, Route 53, and Grafana deployment can be demonstrated.

---

# Author

DevOps Graduation Project

**Track System App (v2)**  
Advanced DevOps Bootcamp  
July 2026