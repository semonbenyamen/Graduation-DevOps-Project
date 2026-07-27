# ============================================================
# SECURITY GROUPS
# ============================================================


# ------------------------------------------------------------
# EKS Control Plane Security Group
# ------------------------------------------------------------

resource "aws_security_group" "eks_cluster" {
  name        = "${var.project_name}-${var.environment}-eks-cluster-sg"
  description = "Security group for the EKS control plane"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-cluster-sg"
  }
}


# Allow EKS worker nodes to communicate with the Kubernetes
# API server on HTTPS port 443.
resource "aws_vpc_security_group_ingress_rule" "eks_cluster_from_nodes_https" {
  security_group_id            = aws_security_group.eks_cluster.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"

  description = "Allow worker nodes to reach EKS control plane on HTTPS"
}


# Allow the EKS control plane to communicate with worker nodes
# through the kubelet port.
resource "aws_vpc_security_group_egress_rule" "eks_cluster_to_nodes_kubelet" {
  security_group_id            = aws_security_group.eks_cluster.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 10250
  to_port     = 10250
  ip_protocol = "tcp"

  description = "Allow EKS control plane to reach kubelet on worker nodes"
}


# Allow the EKS control plane to communicate with worker nodes
# over HTTPS when required by Kubernetes components/webhooks.
resource "aws_vpc_security_group_egress_rule" "eks_cluster_to_nodes_https" {
  security_group_id            = aws_security_group.eks_cluster.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"

  description = "Allow EKS control plane HTTPS traffic to worker nodes"
}


# ------------------------------------------------------------
# EKS Worker Node Security Group
# ------------------------------------------------------------

resource "aws_security_group" "eks_nodes" {
  name        = "${var.project_name}-${var.environment}-eks-nodes-sg"
  description = "Security group for EKS managed worker nodes"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-nodes-sg"

    "kubernetes.io/cluster/${var.project_name}-${var.environment}-eks" = "owned"
  }
}


# Allow all communication between worker nodes.
resource "aws_vpc_security_group_ingress_rule" "eks_nodes_internal" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  ip_protocol = "-1"

  description = "Allow communication between EKS worker nodes"
}


# Allow EKS control plane to reach kubelet.
resource "aws_vpc_security_group_ingress_rule" "eks_nodes_from_cluster_kubelet" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.eks_cluster.id

  from_port   = 10250
  to_port     = 10250
  ip_protocol = "tcp"

  description = "Allow EKS control plane to communicate with kubelet"
}


# Allow the EKS control plane to reach the AWS Load Balancer
# Controller webhook running on worker nodes.
resource "aws_vpc_security_group_ingress_rule" "eks_nodes_from_cluster_lbc_webhook" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.eks_cluster.id

  from_port   = 9443
  to_port     = 9443
  ip_protocol = "tcp"

  description = "Allow EKS control plane to reach AWS Load Balancer Controller webhook"
}


# Allow the EKS control plane security group to send traffic
# to the AWS Load Balancer Controller webhook.
resource "aws_vpc_security_group_egress_rule" "eks_cluster_to_nodes_lbc_webhook" {
  security_group_id            = aws_security_group.eks_cluster.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 9443
  to_port     = 9443
  ip_protocol = "tcp"

  description = "Allow EKS control plane traffic to Load Balancer Controller webhook"
}


# Allow HTTPS communication from EKS control plane to worker nodes.
resource "aws_vpc_security_group_ingress_rule" "eks_nodes_from_cluster_https" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.eks_cluster.id

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"

  description = "Allow HTTPS traffic from EKS control plane"
}


# Worker nodes need outbound connectivity for AWS services,
# ECR image pulls, package repositories, and application traffic.
resource "aws_vpc_security_group_egress_rule" "eks_nodes_all_outbound" {
  security_group_id = aws_security_group.eks_nodes.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow outbound traffic from EKS worker nodes"
}


# ------------------------------------------------------------
# RDS PostgreSQL Security Group
# ------------------------------------------------------------

resource "aws_security_group" "rds" {
  name        = "${var.project_name}-${var.environment}-rds-sg"
  description = "Security group for RDS PostgreSQL database"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-${var.environment}-rds-sg"
  }
}


# PostgreSQL port 5432 is NOT publicly accessible.
# Only EKS worker nodes that use the eks_nodes security group
# are permitted to connect to the RDS database.
resource "aws_vpc_security_group_ingress_rule" "rds_postgresql_from_eks_nodes" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"

  description = "Allow PostgreSQL access only from EKS worker nodes"
}