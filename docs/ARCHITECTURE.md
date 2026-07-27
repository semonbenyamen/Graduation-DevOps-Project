# Track System - Architecture Documentation

## 1. Purpose

This document describes the target production architecture of the Track System DevOps graduation project.

The architecture is designed to provide:

- Network isolation
- Managed Kubernetes orchestration
- Managed PostgreSQL database services
- Secure secret management
- Automated CI/CD
- Container image management
- External application access
- Monitoring and observability

The target environment is Amazon Web Services (AWS).

---

# 2. High-Level Architecture

```mermaid
flowchart TD

    User[Internet Client]

    Route53[Amazon Route 53]
    ALB[Application Load Balancer]

    GitHub[GitHub Actions]

    ECRFrontend[Amazon ECR - Frontend]
    ECRBackend[Amazon ECR - Backend]

    Secrets[AWS Secrets Manager]

    subgraph AWS["AWS Cloud"]

        subgraph VPC["Custom VPC - 10.0.0.0/16"]

            subgraph PublicSubnets["Public Subnets - Multi AZ"]
                ALB
                NAT1[NAT Gateway AZ-1]
                NAT2[NAT Gateway AZ-2]
            end

            subgraph PrivateSubnets["Private Subnets - Multi AZ"]

                subgraph EKS["Amazon EKS"]
                    Frontend[Frontend Pods]
                    Backend[Backend Pods]
                end

                RDS[(Amazon RDS PostgreSQL)]

            end
        end
    end

    User --> Route53
    Route53 --> ALB

    ALB --> Frontend
    ALB --> Backend

    GitHub --> ECRFrontend
    GitHub --> ECRBackend

    ECRFrontend --> Frontend
    ECRBackend --> Backend

    GitHub --> EKS

    Backend --> RDS
    Secrets --> Backend
```

---

# 3. Network Architecture

## VPC

The infrastructure uses a custom VPC.

```text
VPC CIDR:
10.0.0.0/16
```

This provides an isolated AWS network for the application infrastructure.

---

## Public Subnets

Two public subnets are configured across separate Availability Zones.

```text
10.0.1.0/24
10.0.2.0/24
```

The public subnets are intended for:

- Application Load Balancer
- NAT Gateways

The subnets are connected to an Internet Gateway through the public route table.

They are tagged for Kubernetes external load balancer discovery.

---

## Private Subnets

Two private subnets are configured across separate Availability Zones.

```text
10.0.11.0/24
10.0.12.0/24
```

The private subnets host:

- Amazon EKS worker nodes
- Amazon RDS PostgreSQL

Application workloads therefore do not require direct public exposure.

---

# 4. Internet Connectivity

## Internet Gateway

An Internet Gateway is attached to the custom VPC.

It provides internet connectivity for resources located in public subnets.

---

## NAT Gateways

A NAT Gateway is configured for each public subnet.

Traffic flow:

```text
Private Subnet
      ↓
Private Route Table
      ↓
NAT Gateway
      ↓
Internet Gateway
      ↓
Internet
```

This allows private EKS nodes to initiate outbound internet connections without exposing those nodes directly to inbound internet traffic.

---

# 5. Application Entry Point

External application traffic follows:

```text
Internet User
      ↓
Amazon Route 53
      ↓
Application Load Balancer
      ↓
Amazon EKS
```

Route 53 provides the DNS layer.

The AWS Load Balancer Controller is designed to create and manage the Application Load Balancer from Kubernetes Ingress resources.

The application Ingress uses:

```yaml
ingressClassName: alb
```

The ALB is configured as:

```text
Scheme:      internet-facing
Target Type: ip
Listener:    HTTP 80
```

---

# 6. Application Routing

The Application Load Balancer routes requests to Kubernetes services.

```text
/
↓
Frontend Service
↓
React / Nginx Pods
```

API traffic:

```text
/api
↓
Backend Service
↓
Node.js / Express Pods
```

Both Kubernetes services use:

```text
ClusterIP
```

The ALB routes traffic to the application workloads inside the EKS cluster.

---

# 7. Frontend Architecture

The frontend is a React/Vite application.

The production container uses a multi-stage Docker build.

```text
Stage 1
Node.js
↓
npm ci
↓
npm run build
↓
Production static files

Stage 2
Nginx
↓
Static frontend assets
↓
Port 80
```

Nginx also supports forwarding API requests to the backend service.

Internal backend resolution:

```text
backend:8000
```

---

# 8. Backend Architecture

The backend is implemented using:

```text
Node.js
Express
```

The backend container listens on:

```text
8000
```

The backend exposes:

```text
/health
```

for application health validation.

It also exposes:

```text
/metrics
```

for Prometheus monitoring.

---

# 9. Amazon EKS

Amazon EKS provides the Kubernetes control plane.

Application workloads are deployed on an EKS managed node group.

The worker nodes are placed inside:

```text
Private Subnets
```

The application runs multiple replicas.

Example:

```text
Frontend replicas: 2
Backend replicas:  2
```

This provides a foundation for workload availability and Kubernetes rolling deployments.

---

# 10. Amazon ECR

Two Amazon Elastic Container Registry repositories are defined.

```text
track-system-frontend
track-system-backend
```

CI/CD pushes production Docker images to these repositories.

Images are tagged using the Git commit SHA.

Example:

```text
track-system-frontend:<git-sha>
track-system-backend:<git-sha>
```

This creates traceability between:

```text
Source Code
↓
Git Commit
↓
Docker Image
↓
Kubernetes Deployment
```

---

# 11. Database Architecture

The production database is:

```text
Amazon RDS PostgreSQL
```

The RDS instance is:

- Located in private subnets
- Not publicly accessible
- Protected by a dedicated security group
- Accessible by the EKS workloads on PostgreSQL port 5432

Application flow:

```text
Backend Pod
     ↓
TCP 5432
     ↓
RDS Security Group
     ↓
Amazon RDS PostgreSQL
```

The database stores:

- User information
- Authentication-related application data
- Leave requests and Track System records

---

# 12. Security Groups

The infrastructure contains dedicated security groups for:

```text
EKS Control Plane
EKS Worker Nodes
Amazon RDS
EKS Auth VPC Endpoint
```

## PostgreSQL Security

PostgreSQL uses:

```text
TCP 5432
```

The RDS ingress rule references the EKS worker-node security group.

The database is not configured with:

```text
0.0.0.0/0 → 5432
```

---

## EKS Control Plane Communication

The EKS control plane communicates with worker nodes through required Kubernetes ports.

The AWS Load Balancer Controller webhook communication uses:

```text
TCP 9443
```

---

# 13. AWS Secrets Manager

Sensitive runtime credentials are not hardcoded into the application Helm chart.

AWS Secrets Manager stores:

```text
Database username
Database password
Database name
Database port
JWT secret
```

Logical flow:

```text
AWS Secrets Manager
        ↓
EKS Pod Identity
        ↓
Backend ServiceAccount
        ↓
Secrets Store CSI
        ↓
Backend Pod
```

---

# 14. EKS Pod Identity

The backend Kubernetes ServiceAccount is:

```text
track-system-backend
```

Terraform defines an EKS Pod Identity association between:

```text
EKS Cluster
+
track-system namespace
+
track-system-backend ServiceAccount
+
IAM Role
```

The IAM policy is limited to the required Secrets Manager operations.

This avoids storing permanent AWS credentials inside Kubernetes manifests.

---

# 15. AWS Load Balancer Controller

The AWS Load Balancer Controller is designed to run inside:

```text
kube-system
```

with Kubernetes ServiceAccount:

```text
aws-load-balancer-controller
```

Terraform defines:

- IAM policy
- IAM role
- EKS Pod Identity association

The controller watches the Kubernetes Ingress and manages the corresponding AWS load balancer.

---

# 16. Route 53

Route 53 represents the DNS layer of the production architecture.

Target traffic flow:

```text
Application Domain
       ↓
Route 53 Alias
       ↓
Application Load Balancer
```

Route 53 is configurable through Terraform.

It remains disabled during local validation because a real AWS account, domain, and deployed ALB are required.

Terraform variable:

```hcl
enable_route53 = false
```

For a production environment this must be configured with a real domain.

---

# 17. CI/CD Architecture

Two GitHub Actions pipelines are defined.

```text
.github/workflows/
├── terraform.yml
└── app-deploy.yml
```

---

## Terraform Infrastructure Pipeline

```text
Infrastructure change
       ↓
GitHub Actions
       ↓
terraform fmt -check
       ↓
terraform validate
       ↓
terraform plan
       ↓
Plan Artifact
       ↓
terraform apply
```

A manual destroy operation is also defined.

Remote Terraform state is designed to use:

```text
Amazon S3
+
DynamoDB Lock Table
```

---

## Application Pipeline

```text
Application change
       ↓
Validation
       ↓
Frontend Build
       ↓
Backend Check
       ↓
Helm Lint
       ↓
Docker Build
       ↓
AWS Authentication
       ↓
Amazon ECR Push
       ↓
EKS Authentication
       ↓
Helm Upgrade
```

The Helm image tag is dynamically set using:

```text
Git commit SHA
```

---

# 18. Monitoring Architecture

Prometheus and Grafana are designed to run inside:

```text
monitoring
```

namespace.

Architecture:

```text
Backend /metrics
       ↓
Prometheus
       ↓
Grafana
       ↓
Track System Application Monitoring Dashboard
```

Prometheus scrapes:

```text
backend.track-system.svc.cluster.local:8000/metrics
```

using:

```text
job_name: track-system
```

---

# 19. Grafana

Grafana is configured with Prometheus as its default datasource.

Internal datasource address:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

The supplied dashboard is:

```text
grafana_dashboard.json
```

Dashboard:

```text
Track System Application Monitoring
```

Metrics include:

- Application health
- CPU usage
- Memory usage
- Database storage capacity

---

# 20. Monitoring Data Flow

```text
Node.js Backend
      ↓
/metrics
      ↓
Prometheus
      ↓
PromQL
      ↓
Grafana
      ↓
Dashboard Panels
```

---

# 21. Terraform State Architecture

The project provides a separate bootstrap module:

```text
infra/bootstrap/
```

Its purpose is to create infrastructure required by the Terraform backend before the main infrastructure is initialized.

Target architecture:

```text
Terraform
    ↓
Amazon S3
    └── terraform.tfstate

Terraform Locking
    ↓
DynamoDB
    └── LockID
```

The S3 bucket configuration includes:

- Encryption
- Versioning
- Block Public Access

---

# 22. Availability Design

The architecture distributes infrastructure across multiple Availability Zones.

```text
Availability Zone 1
├── Public Subnet
└── Private Subnet

Availability Zone 2
├── Public Subnet
└── Private Subnet
```

This design supports:

- Multi-AZ networking
- Multiple EKS nodes
- ALB subnet availability
- RDS subnet-group requirements

---

# 23. Security Design Summary

Security controls implemented by the architecture include:

1. EKS nodes deployed in private subnets.
2. RDS deployed in private subnets.
3. RDS public access disabled.
4. PostgreSQL port restricted by security groups.
5. Database password generated rather than hardcoded.
6. Sensitive runtime values stored in Secrets Manager.
7. EKS Pod Identity for AWS access.
8. Docker backend running as a non-root user.
9. Terraform state designed for encrypted S3 storage.
10. S3 Terraform state bucket protected from public access.
11. GitHub repository does not contain AWS credentials.
12. AWS deployment jobs can be disabled for safe CI validation.

---

# 24. Local Validation Architecture

Because live AWS infrastructure requires authorized AWS credentials, the project supports extensive local validation.

Validated locally:

```text
Docker Build
      ↓
Docker Runtime
      ↓
Frontend
      ↓
Backend
      ↓
Local PostgreSQL
```

Infrastructure code:

```text
Terraform
      ↓
fmt
      ↓
validate
```

Kubernetes:

```text
Helm
      ↓
lint
      ↓
template
```

Monitoring:

```text
Prometheus Helm Chart
      ↓
lint / template

Grafana Helm Chart
      ↓
lint / template
```

CI:

```text
GitHub Actions
├── Application Validation → PASS
├── Docker Build → PASS
├── Terraform Validation → PASS
└── AWS Deployment → SKIPPED when disabled
```

---

# 25. Production Architecture vs Local Validation

The repository contains the complete configuration for the target AWS architecture.

However, live provisioning requires:

- AWS account
- AWS IAM permissions
- GitHub AWS role
- ECR repositories
- Running EKS cluster
- RDS instance
- Application Load Balancer
- Route 53 domain configuration

Without authorized AWS credentials, the project is validated using non-destructive local and CI checks.

No documentation should interpret local validation as proof that AWS resources currently exist.

---

# 26. Assignment Compatibility Note

The production architecture uses:

```text
Amazon RDS PostgreSQL
```

as the application database.

The supplied Grafana dashboard specification also contains the following Kubernetes PVC metric:

```promql
kube_persistentvolumeclaim_resource_requests_storage_bytes{persistentvolumeclaim="db-pvc"}
```

The query is retained in the supplied dashboard for assignment compatibility.

It does not change the production database architecture: PostgreSQL remains designed to run on Amazon RDS.

---

# 27. Architecture Summary

The final target architecture can be summarized as:

```text
                           Internet
                              │
                              ▼
                         Route 53
                              │
                              ▼
                             ALB
                              │
                 ┌────────────┴────────────┐
                 ▼                         ▼
              Frontend                  Backend
              EKS Pods                  EKS Pods
                                            │
                    ┌───────────────────────┼───────────────────┐
                    ▼                       ▼                   ▼
                   RDS              Secrets Manager        Prometheus
                                                               │
                                                               ▼
                                                             Grafana


GitHub Actions
      │
      ├─────────────► Terraform Infrastructure
      │
      ├─────────────► Amazon ECR
      │
      └─────────────► Helm Deployment to EKS
```

This architecture provides the foundation for a secure, automated, observable, and containerized AWS application deployment.