# ============================================================
# AMAZON ELASTIC KUBERNETES SERVICE (EKS)
# ============================================================


# ------------------------------------------------------------
# EKS Cluster
# ------------------------------------------------------------

resource "aws_eks_cluster" "main" {
  name     = "${var.project_name}-${var.environment}-eks"
  role_arn = aws_iam_role.eks_cluster.arn

  # The EKS control-plane network interfaces are placed
  # across the two private subnets.
  vpc_config {
    subnet_ids = aws_subnet.private[*].id

    security_group_ids = [
      aws_security_group.eks_cluster.id
    ]

    # Private access allows worker nodes inside the VPC to
    # communicate directly with the Kubernetes API endpoint.
    endpoint_private_access = true

    # Public access is enabled so kubectl and GitHub Actions
    # can authenticate with the cluster during this project.
    endpoint_public_access = true
  }

  # Enable important EKS control-plane logs.
  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator"
  ]

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks"
  }
}


# ------------------------------------------------------------
# EC2 Launch Template for EKS Worker Nodes
# ------------------------------------------------------------
#
# We use a launch template so our custom worker-node security
# group is actually attached to the EC2 instances.
#
# Because custom security groups are supplied, the EKS-created
# cluster security group is explicitly included as well.
# ------------------------------------------------------------

resource "aws_launch_template" "eks_nodes" {
  name_prefix = "${var.project_name}-${var.environment}-eks-nodes-"

  vpc_security_group_ids = [
    aws_security_group.eks_nodes.id,
    aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
  ]

  # Require Instance Metadata Service v2.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-${var.environment}-eks-node"
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-node-launch-template"
  }
}


# ------------------------------------------------------------
# EKS Managed Node Group
# ------------------------------------------------------------

resource "aws_eks_node_group" "main" {
  cluster_name = aws_eks_cluster.main.name

  node_group_name = "${var.project_name}-${var.environment}-nodes"

  node_role_arn = aws_iam_role.eks_nodes.arn

  # Worker nodes must run only inside the private subnets.
  subnet_ids = aws_subnet.private[*].id

  capacity_type = "ON_DEMAND"

  instance_types = [
    var.eks_node_instance_type
  ]

  scaling_config {
    desired_size = var.eks_desired_nodes
    min_size     = var.eks_min_nodes
    max_size     = var.eks_max_nodes
  }

  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.eks_nodes.id
    version = aws_launch_template.eks_nodes.latest_version
  }

  labels = {
    environment = var.environment
    application = "track-system"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_ecr_pull_policy,
    aws_iam_role_policy_attachment.eks_cni_policy
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-node-group"
  }
}