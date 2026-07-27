# ============================================================
# VPC ENDPOINTS
# ============================================================


# ------------------------------------------------------------
# Security Group for the EKS Auth VPC Endpoint
# ------------------------------------------------------------

resource "aws_security_group" "eks_auth_endpoint" {
  name        = "${var.project_name}-${var.environment}-eks-auth-endpoint-sg"
  description = "Security group for the EKS Auth VPC interface endpoint"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-auth-endpoint-sg"
  }
}


# Allow EKS worker nodes to connect to the EKS Auth API
# over HTTPS.
resource "aws_vpc_security_group_ingress_rule" "eks_auth_from_nodes" {
  security_group_id            = aws_security_group.eks_auth_endpoint.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"

  description = "Allow HTTPS access from EKS worker nodes"
}


# ------------------------------------------------------------
# EKS Auth Interface VPC Endpoint
#
# The EKS Pod Identity Agent uses the EKS Auth API to obtain
# temporary IAM credentials for application pods.
# ------------------------------------------------------------

resource "aws_vpc_endpoint" "eks_auth" {
  vpc_id = aws_vpc.main.id

  service_name = "com.amazonaws.${var.aws_region}.eks-auth"

  vpc_endpoint_type = "Interface"

  subnet_ids = aws_subnet.private[*].id

  private_dns_enabled = true

  security_group_ids = [
    aws_security_group.eks_auth_endpoint.id
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-auth-endpoint"
  }
}