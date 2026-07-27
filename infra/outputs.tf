# ============================================================
# NETWORK OUTPUTS
# ============================================================

output "vpc_id" {
  description = "ID of the Track System VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "availability_zones" {
  description = "Availability Zones used by the project."
  value = [
    data.aws_availability_zones.available.names[0],
    data.aws_availability_zones.available.names[1]
  ]
}

output "nat_gateway_ids" {
  description = "IDs of the NAT Gateways."
  value       = aws_nat_gateway.main[*].id
}


# ============================================================
# SECURITY GROUP OUTPUTS
# ============================================================

output "eks_cluster_security_group_id" {
  description = "Security Group ID used by the EKS control plane."
  value       = aws_security_group.eks_cluster.id
}

output "eks_nodes_security_group_id" {
  description = "Security Group ID used by the EKS worker nodes."
  value       = aws_security_group.eks_nodes.id
}

output "rds_security_group_id" {
  description = "Security Group ID used by the RDS PostgreSQL database."
  value       = aws_security_group.rds.id
}


# ============================================================
# ECR OUTPUTS
# ============================================================

output "ecr_frontend_repository_name" {
  description = "Name of the frontend ECR repository."
  value       = aws_ecr_repository.frontend.name
}

output "ecr_frontend_repository_url" {
  description = "URL of the frontend ECR repository."
  value       = aws_ecr_repository.frontend.repository_url
}

output "ecr_backend_repository_name" {
  description = "Name of the backend ECR repository."
  value       = aws_ecr_repository.backend.name
}

output "ecr_backend_repository_url" {
  description = "URL of the backend ECR repository."
  value       = aws_ecr_repository.backend.repository_url
}


# ============================================================
# RDS OUTPUTS
# ============================================================

output "rds_instance_id" {
  description = "RDS PostgreSQL instance identifier."
  value       = aws_db_instance.postgres.id
}

output "rds_endpoint" {
  description = "DNS address of the PostgreSQL RDS instance."
  value       = aws_db_instance.postgres.address
}

output "rds_port" {
  description = "PostgreSQL database port."
  value       = aws_db_instance.postgres.port
}

output "rds_database_name" {
  description = "Application PostgreSQL database name."
  value       = aws_db_instance.postgres.db_name
}

output "rds_username" {
  description = "PostgreSQL master username."
  value       = aws_db_instance.postgres.username
}


# ============================================================
# SECRETS MANAGER OUTPUTS
# ============================================================

output "database_secret_arn" {
  description = "ARN of the AWS Secrets Manager secret containing database credentials."
  value       = aws_secretsmanager_secret.db_credentials.arn
}

output "database_secret_name" {
  description = "Name of the AWS Secrets Manager database secret."
  value       = aws_secretsmanager_secret.db_credentials.name
}

# ============================================================
# EKS OUTPUTS
# ============================================================

output "eks_cluster_name" {
  description = "Name of the Amazon EKS cluster."
  value       = aws_eks_cluster.main.name
}

output "eks_cluster_arn" {
  description = "ARN of the Amazon EKS cluster."
  value       = aws_eks_cluster.main.arn
}

output "eks_cluster_endpoint" {
  description = "Kubernetes API endpoint of the EKS cluster."
  value       = aws_eks_cluster.main.endpoint
}

output "eks_cluster_security_group" {
  description = "Security group automatically created by Amazon EKS."
  value       = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}

output "eks_node_group_name" {
  description = "Name of the EKS managed node group."
  value       = aws_eks_node_group.main.node_group_name
}

output "eks_cluster_role_arn" {
  description = "IAM role ARN used by the EKS control plane."
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "IAM role ARN used by the EKS worker nodes."
  value       = aws_iam_role.eks_nodes.arn
}

# ============================================================
# EKS POD IDENTITY OUTPUTS
# ============================================================

output "backend_pod_identity_role_arn" {
  description = "IAM role ARN assumed by Track System backend pods."
  value       = aws_iam_role.backend_pod_identity.arn
}

output "backend_pod_identity_association_id" {
  description = "ID of the EKS Pod Identity association for the backend."
  value       = aws_eks_pod_identity_association.backend.association_id
}

output "eks_auth_vpc_endpoint_id" {
  description = "VPC interface endpoint used by the EKS Pod Identity Agent."
  value       = aws_vpc_endpoint.eks_auth.id
}

output "application_namespace" {
  description = "Kubernetes namespace used by the Track System application."
  value       = var.kubernetes_namespace
}

output "backend_service_account" {
  description = "Kubernetes service account used by backend pods."
  value       = var.backend_service_account_name
}

# ============================================================
# AWS LOAD BALANCER CONTROLLER OUTPUTS
# ============================================================

output "load_balancer_controller_role_arn" {
  description = "IAM role ARN used by the AWS Load Balancer Controller."
  value       = aws_iam_role.load_balancer_controller.arn
}

output "load_balancer_controller_policy_arn" {
  description = "IAM policy ARN used by the AWS Load Balancer Controller."
  value       = aws_iam_policy.load_balancer_controller.arn
}

output "load_balancer_controller_pod_identity_association_id" {
  description = "EKS Pod Identity association ID for the AWS Load Balancer Controller."
  value       = aws_eks_pod_identity_association.load_balancer_controller.association_id
}

# ============================================================
# ROUTE 53 OUTPUTS
# ============================================================

output "route53_hosted_zone_id" {
  description = "Route 53 hosted zone ID when Route 53 is enabled."
  value = var.enable_route53 ? (
    aws_route53_zone.main[0].zone_id
  ) : null
}

output "application_domain_name" {
  description = "DNS name used by the Track System application."
  value = var.enable_route53 ? (
    var.application_domain
  ) : null
}