# Terraform Infrastructure Documentation

## 1. Overview

Terraform is used as the Infrastructure as Code (IaC) solution for the Track System DevOps project.

The Terraform configuration defines the target AWS infrastructure required to run the application on Amazon EKS.

The infrastructure covers:

- VPC networking
- Public and private subnets
- Internet and NAT connectivity
- Security groups
- Amazon ECR
- Amazon EKS
- EKS managed worker nodes
- Amazon RDS PostgreSQL
- AWS Secrets Manager
- IAM roles and policies
- EKS Pod Identity
- AWS Load Balancer Controller permissions
- Route 53 preparation
- Terraform remote-state bootstrap

The configuration is located in:

```text
infra/
```

---

# 2. Terraform Directory Structure

```text
infra/
│
├── bootstrap/
│   ├── main.tf
│   ├── outputs.tf
│   ├── provider.tf
│   ├── terraform.tfvars
│   ├── variables.tf
│   └── versions.tf
│
├── policies/
│   └── aws-load-balancer-controller-policy.json
│
├── main.tf
├── versions.tf
├── provider.tf
├── variables.tf
├── kubernetes-variables.tf
├── terraform.tfvars
│
├── vpc.tf
├── vpc-endpoints.tf
├── security-groups.tf
│
├── ecr.tf
├── secrets.tf
├── rds.tf
│
├── iam.tf
├── eks.tf
├── pod-identity.tf
├── load-balancer-controller.tf
│
├── route53.tf
├── route53-variables.tf
└── outputs.tf
```

Terraform automatically loads all `.tf` files in the same root module.

Therefore, the infrastructure is separated into logical files rather than placing all resources inside one large `main.tf` file.

This improves:

- Readability
- Maintainability
- Troubleshooting
- Code review
- Documentation

---

# 3. Terraform Version

The project was locally validated using:

```text
Terraform v1.15.8
```

The configuration requires:

```hcl
terraform {
  required_version = ">= 1.15.0"
}
```

---

# 4. Terraform Providers

The project uses the following providers:

```text
hashicorp/aws
hashicorp/random
```

The AWS provider manages AWS infrastructure.

The Random provider is used for secure generated runtime values such as database passwords and JWT secrets.

Example:

```hcl
required_providers {
  aws = {
    source  = "hashicorp/aws"
    version = "~> 6.0"
  }

  random = {
    source  = "hashicorp/random"
    version = "~> 3.9"
  }
}
```

---

# 5. AWS Provider

The AWS provider is configured in:

```text
infra/provider.tf
```

Default region:

```text
eu-central-1
```

Resources also receive common tags.

Example:

```text
Project
Environment
ManagedBy
```

This makes AWS resources easier to identify and manage.

---

# 6. General Terraform Variables

General variables include:

```text
aws_region
project_name
environment
```

Current development values:

```text
aws_region   = eu-central-1
project_name = track-system
environment  = dev
```

These values are used for resource naming and tagging.

Example generated resource name:

```text
track-system-dev-eks
```

---

# 7. Network Variables

The VPC uses:

```text
10.0.0.0/16
```

Public subnet CIDRs:

```text
10.0.1.0/24
10.0.2.0/24
```

Private subnet CIDRs:

```text
10.0.11.0/24
10.0.12.0/24
```

Terraform validation ensures that at least two public and two private subnet CIDRs are supplied.

---

# 8. VPC Configuration

File:

```text
infra/vpc.tf
```

This file defines the primary AWS networking resources.

Resources include:

```text
Custom VPC
Internet Gateway
Public Subnets
Private Subnets
Public Route Table
Private Route Tables
Elastic IP Addresses
NAT Gateways
Route Table Associations
```

---

# 9. Availability Zones

Terraform reads available AWS Availability Zones dynamically.

The first two available zones are used to distribute the public and private subnets.

Conceptually:

```text
Availability Zone A
├── Public Subnet
└── Private Subnet

Availability Zone B
├── Public Subnet
└── Private Subnet
```

This provides a Multi-AZ network layout.

---

# 10. Public Subnets

Public subnets have:

```text
map_public_ip_on_launch = true
```

They are intended for internet-facing components such as:

- Application Load Balancer
- NAT Gateways

Kubernetes discovery tagging is included for external load balancers.

Example tag:

```text
kubernetes.io/role/elb = 1
```

---

# 11. Private Subnets

Private subnets do not automatically assign public IP addresses.

They are intended for:

- EKS worker nodes
- Amazon RDS PostgreSQL

They also include the Kubernetes internal load balancer discovery tag:

```text
kubernetes.io/role/internal-elb = 1
```

---

# 12. Internet Gateway

The Internet Gateway provides internet connectivity to the public subnets.

Public route:

```text
0.0.0.0/0
     ↓
Internet Gateway
```

---

# 13. NAT Gateways

Two NAT Gateways are defined.

Each NAT Gateway is placed in a separate public subnet.

Private subnet routing:

```text
Private Subnet 1
      ↓
NAT Gateway 1
      ↓
Internet

Private Subnet 2
      ↓
NAT Gateway 2
      ↓
Internet
```

This allows private workloads to initiate outbound connections without assigning public IP addresses to the workloads.

---

# 14. Security Groups

File:

```text
infra/security-groups.tf
```

Dedicated security groups exist for:

```text
EKS control plane
EKS worker nodes
Amazon RDS
```

This separates network permissions between infrastructure components.

---

# 15. EKS Control Plane Security

The EKS control plane security group permits required communication between the Kubernetes control plane and worker nodes.

Relevant ports include:

```text
443
10250
9443
```

Port `9443` is used for communication with the AWS Load Balancer Controller webhook.

---

# 16. EKS Worker Security

Worker nodes can communicate with other worker nodes as required for Kubernetes networking.

The worker security group also allows required traffic from the EKS control plane.

Worker nodes are configured with outbound access so they can access required external services.

---

# 17. RDS Security

The RDS security group allows:

```text
TCP 5432
```

only from the EKS worker-node security group.

Conceptually:

```text
EKS Worker Nodes
       ↓
     5432
       ↓
Amazon RDS
```

It does not intentionally expose PostgreSQL to:

```text
0.0.0.0/0
```

---

# 18. Amazon ECR

File:

```text
infra/ecr.tf
```

Two ECR repositories are defined:

```text
track-system-frontend
track-system-backend
```

The repositories are used by the application CI/CD pipeline.

Configuration includes:

- Image scanning on push
- AES256 encryption
- Application-specific tags

The CI pipeline later pushes images using Git commit SHA tags.

---

# 19. AWS Secrets Manager

File:

```text
infra/secrets.tf
```

The project avoids storing production database passwords directly in:

```text
terraform.tfvars
```

Terraform generates secure values for:

```text
Database password
JWT secret
```

These values are intended to be stored in AWS Secrets Manager.

The secret contains application runtime information including:

```text
username
password
dbname
engine
port
jwtSecret
```

---

# 20. Ephemeral Secret Handling

Terraform ephemeral values are used for sensitive generated values.

The design reduces unnecessary persistence of generated secret values in normal Terraform configuration output.

Sensitive values are not exposed using Terraform outputs.

For example, there is intentionally no:

```text
database_password
```

Terraform output.

---

# 21. Amazon RDS PostgreSQL

File:

```text
infra/rds.tf
```

The application production database is designed to use:

```text
Amazon RDS PostgreSQL
```

The RDS instance configuration includes:

```text
Private DB subnet group
Encrypted storage
PostgreSQL port 5432
Private accessibility
Dedicated RDS security group
Automated backups
```

The instance is configured with:

```text
publicly_accessible = false
```

---

# 22. RDS DB Subnet Group

The DB subnet group uses the private subnets.

Conceptually:

```text
Private Subnet AZ-1
        +
Private Subnet AZ-2
        ↓
RDS DB Subnet Group
        ↓
PostgreSQL
```

This keeps the database within the private network.

---

# 23. IAM Roles

File:

```text
infra/iam.tf
```

The project defines separate IAM roles for:

```text
EKS Cluster
EKS Worker Nodes
```

The EKS cluster role trusts:

```text
eks.amazonaws.com
```

The worker-node role trusts:

```text
ec2.amazonaws.com
```

Required AWS managed policies are attached for EKS cluster and worker-node operation.

---

# 24. Amazon EKS

File:

```text
infra/eks.tf
```

The EKS configuration defines:

```text
EKS Cluster
Managed Node Group
EC2 Launch Template
Cluster Logging
Network Configuration
```

Cluster name:

```text
track-system-dev-eks
```

---

# 25. EKS Networking

The EKS cluster is associated with private subnets.

Worker nodes therefore operate in the private network.

Cluster API configuration supports the Terraform-defined networking design.

Control-plane logging includes:

```text
api
audit
authenticator
```

---

# 26. EKS Managed Node Group

The managed node group is configured using variables.

Default configuration:

```text
Instance type: t3.medium

Desired nodes: 2
Minimum nodes: 2
Maximum nodes: 3
```

This provides a small development-oriented worker configuration.

Actual production capacity should be adjusted according to application load and cost requirements.

---

# 27. EC2 Launch Template

A launch template is used for the EKS worker nodes.

The template associates the worker nodes with the required security groups.

Instance Metadata Service configuration requires IMDSv2.

This improves EC2 metadata security.

---

# 28. EKS Auth VPC Endpoint

File:

```text
infra/vpc-endpoints.tf
```

An interface VPC endpoint is defined for:

```text
eks-auth
```

This supports private EKS Pod Identity communication.

The endpoint is placed inside the private subnets.

Access to the endpoint is restricted to the EKS worker-node security group over:

```text
TCP 443
```

---

# 29. EKS Pod Identity

File:

```text
infra/pod-identity.tf
```

The project uses EKS Pod Identity for backend access to AWS Secrets Manager.

The Kubernetes ServiceAccount is:

```text
track-system-backend
```

The namespace is:

```text
track-system
```

Terraform defines:

```text
IAM role
IAM policy
Policy attachment
EKS Pod Identity association
```

---

# 30. Backend Secrets IAM Policy

The backend Pod Identity IAM policy is limited to the required secret.

Required permissions include:

```text
secretsmanager:GetSecretValue
secretsmanager:DescribeSecret
```

The policy is scoped to the Track System database secret.

This follows a least-privilege approach compared with granting broad Secrets Manager access.

---

# 31. EKS Pod Identity Agent

The project configures the:

```text
eks-pod-identity-agent
```

EKS add-on.

The backend Pod Identity association depends on the agent being available.

---

# 32. AWS Load Balancer Controller IAM

File:

```text
infra/load-balancer-controller.tf
```

The project defines:

```text
AWS Load Balancer Controller IAM Policy
IAM Role
Policy Attachment
EKS Pod Identity Association
```

Kubernetes ServiceAccount:

```text
aws-load-balancer-controller
```

Namespace:

```text
kube-system
```

The policy definition is stored under:

```text
infra/policies/aws-load-balancer-controller-policy.json
```

---

# 33. Route 53

Files:

```text
infra/route53.tf
infra/route53-variables.tf
```

Route 53 support is prepared for production DNS mapping.

Target architecture:

```text
Domain
  ↓
Route 53
  ↓
ALB
```

Because local development does not have a real AWS account, domain, or running ALB, Route 53 is disabled by default.

```hcl
enable_route53 = false
```

Production deployment requires a valid domain and load-balancer information.

---

# 34. Terraform Outputs

File:

```text
infra/outputs.tf
```

Important outputs include:

### Networking

```text
VPC ID
VPC CIDR
Public subnet IDs
Private subnet IDs
Availability Zones
NAT Gateway IDs
```

### Security

```text
EKS cluster security group
EKS node security group
RDS security group
```

### ECR

```text
Frontend repository URL
Backend repository URL
```

### RDS

```text
RDS instance ID
RDS endpoint
RDS port
Database name
Database username
```

### EKS

```text
Cluster name
Cluster ARN
Cluster endpoint
Node group name
IAM role ARNs
```

### Secrets Manager

```text
Database secret ARN
Database secret name
```

### Pod Identity

```text
Backend IAM role ARN
Pod Identity association ID
```

Sensitive database passwords are deliberately not exposed as outputs.

---

# 35. Remote Terraform State

The main infrastructure is designed to use remote Terraform state.

Target backend:

```text
Amazon S3
```

State locking requirement:

```text
DynamoDB
```

The project also prepares S3 lock-file support.

---

# 36. Bootstrap Terraform Module

Directory:

```text
infra/bootstrap/
```

The bootstrap configuration is separate because the S3 bucket used by the main Terraform backend must exist before the main backend can initialize.

The bootstrap configuration is therefore intended to run first.

---

# 37. Bootstrap Resources

The bootstrap module defines:

```text
S3 Terraform State Bucket
DynamoDB Lock Table
```

The S3 bucket includes:

```text
Versioning
Server-Side Encryption
Block Public Access
```

The DynamoDB partition key is:

```text
LockID
```

---

# 38. Why Bootstrap Is Separate

Creating the remote-state bucket from the same Terraform configuration that already depends on that bucket creates a bootstrap dependency problem.

Therefore:

```text
Bootstrap Terraform
       ↓
Create S3 + DynamoDB
       ↓
Main Terraform Backend
       ↓
Main AWS Infrastructure
```

---

# 39. Terraform Initialization

For local configuration validation:

```bash
cd infra
terraform init
```

When validating without using an AWS remote backend:

```bash
terraform init -backend=false
```

---

# 40. Terraform Formatting

Run:

```bash
terraform fmt -recursive
```

CI checks formatting using:

```bash
terraform fmt -check -recursive
```

No output from `terraform fmt -check` normally means the formatting check passed.

---

# 41. Terraform Validation

Run:

```bash
terraform validate
```

Successful local result:

```text
Success! The configuration is valid.
```

The configuration was successfully validated locally during project development.

---

# 42. Bootstrap Validation

The bootstrap module can be checked independently.

Example:

```bash
terraform -chdir=bootstrap init -backend=false
terraform -chdir=bootstrap validate
```

This checks the bootstrap Terraform configuration without creating AWS resources.

---

# 43. Terraform Plan

A real AWS Terraform plan requires:

- AWS account
- Valid AWS authentication
- Required IAM permissions
- Available remote-state backend

Command:

```bash
terraform plan -out=tfplan
```

The plan provides a preview of intended infrastructure changes.

It does not create the infrastructure.

---

# 44. Terraform Apply

Production infrastructure creation would use:

```bash
terraform apply tfplan
```

or the corresponding GitHub Actions workflow.

The project contains the apply stage because it is part of the target CI/CD design.

For the current validation environment, AWS-dependent execution remains disabled.

---

# 45. Terraform Destroy

The infrastructure workflow also defines a manual destroy operation.

Equivalent Terraform command:

```bash
terraform destroy
```

Destructive operations must only be performed against an authorized AWS environment.

---

# 46. GitHub Actions Terraform Workflow

Workflow:

```text
.github/workflows/terraform.yml
```

The Terraform CI/CD flow is:

```text
Checkout Repository
        ↓
Setup Terraform
        ↓
terraform fmt -check
        ↓
terraform init
        ↓
terraform validate
        ↓
terraform plan
        ↓
Upload Plan Artifact
        ↓
terraform apply
```

A manual destroy action is also available.

---

# 47. Safe CI Validation

The repository uses:

```text
ENABLE_AWS_DEPLOYMENT
```

to control AWS-dependent operations.

Current validation mode:

```text
ENABLE_AWS_DEPLOYMENT=false
```

Result:

```text
Terraform Validate                 PASS
AWS Plan / Apply / Destroy         SKIPPED
```

This allows GitHub Actions CI validation without falsely attempting to create infrastructure without AWS credentials.

---

# 48. Required GitHub Configuration for AWS Deployment

Before real AWS execution, the following must be configured.

Repository variable:

```text
ENABLE_AWS_DEPLOYMENT=true
```

Required GitHub secrets include:

```text
AWS_ROLE_ARN
TF_STATE_BUCKET
TF_LOCK_TABLE
```

The application workflow also requires infrastructure-derived values such as:

```text
RDS_ENDPOINT
DATABASE_SECRET_ARN
```

---

# 49. Terraform Local Validation Evidence

During development the following commands succeeded:

```bash
terraform fmt -recursive
terraform validate
```

Result:

```text
Success! The configuration is valid.
```

Validation was repeated after major infrastructure stages, including:

```text
VPC
Security Groups
ECR
RDS
Secrets Manager
EKS
Pod Identity
AWS Load Balancer Controller
Route 53
```

---

# 50. Important Validation Limitation

`terraform validate` verifies Terraform configuration consistency.

It does not prove that AWS resources were created.

Similarly:

```text
Helm lint
Docker build
GitHub CI validation
```

do not represent successful AWS provisioning.

Live AWS infrastructure requires actual AWS authentication and execution.

This distinction is intentionally documented to keep the project evidence accurate.

---

# 51. Cost Awareness

The target architecture contains AWS services that may generate charges when provisioned.

Examples include:

```text
Amazon EKS
EC2 Worker Nodes
NAT Gateways
Amazon RDS
VPC Interface Endpoints
Application Load Balancer
```

Therefore infrastructure must not be applied to an AWS account without understanding the associated cost and cleanup requirements.

---

# 52. Terraform Security Practices

The Terraform configuration follows several security principles:

- No production database password in `terraform.tfvars`
- Generated database credentials
- Secrets Manager for runtime secrets
- RDS private networking
- RDS public access disabled
- Security-group-restricted PostgreSQL traffic
- Private EKS worker subnets
- Pod Identity instead of static AWS keys in Pods
- Encrypted remote-state design
- S3 public access blocking
- Sensitive passwords excluded from Terraform outputs
- GitHub AWS operations disabled when credentials are unavailable

---

# 53. Terraform Execution Order

The intended AWS deployment order is:

```text
1. AWS Authentication
       ↓
2. Bootstrap Terraform Backend
       ↓
3. Obtain S3 Bucket and DynamoDB Table
       ↓
4. Configure Main Terraform Remote Backend
       ↓
5. terraform init
       ↓
6. terraform fmt -check
       ↓
7. terraform validate
       ↓
8. terraform plan
       ↓
9. Review Plan
       ↓
10. terraform apply
```

For validation-only operation the process stops before resource creation.

---

# 54. Summary

Terraform provides the Infrastructure as Code foundation for the Track System project.

It defines the target:

```text
Network
+
Security
+
Container Registry
+
Kubernetes
+
Database
+
Secrets
+
DNS
+
AWS Integrations
```

The configuration is modular, locally validated, CI validated, and structured for future execution against an authorized AWS environment.