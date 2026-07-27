# ============================================================
# EKS POD IDENTITY FOR BACKEND
# ============================================================


# ------------------------------------------------------------
# EKS Pod Identity Agent
#
# This add-on runs an agent on the EKS worker nodes and
# provides temporary IAM credentials to authorized pods.
# ------------------------------------------------------------

resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "eks-pod-identity-agent"

  depends_on = [
    aws_eks_node_group.main
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-pod-identity-agent"
  }
}


# ------------------------------------------------------------
# Backend Pod Identity IAM Role
# ------------------------------------------------------------

resource "aws_iam_role" "backend_pod_identity" {
  name = "${var.project_name}-${var.environment}-backend-pod-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowEksAuthToAssumeRoleForPodIdentity"
        Effect = "Allow"

        Principal = {
          Service = "pods.eks.amazonaws.com"
        }

        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-backend-pod-role"
  }
}


# ------------------------------------------------------------
# Backend Secrets Manager Read Policy
#
# The backend pod is permitted to read ONLY the database
# secret created for this application.
# ------------------------------------------------------------

resource "aws_iam_policy" "backend_secrets_read" {
  name        = "${var.project_name}-${var.environment}-backend-secrets-read"
  description = "Allow Track System backend pods to read the database secret"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadTrackSystemDatabaseSecret"
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]

        Resource = aws_secretsmanager_secret.db_credentials.arn
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-backend-secrets-read"
  }
}


# Attach the Secrets Manager permissions to the backend
# Pod Identity role.
resource "aws_iam_role_policy_attachment" "backend_secrets_read" {
  role       = aws_iam_role.backend_pod_identity.name
  policy_arn = aws_iam_policy.backend_secrets_read.arn
}


# ------------------------------------------------------------
# EKS Pod Identity Association
#
# Any backend Pod using this Kubernetes ServiceAccount:
#
#   namespace:      track-system
#   serviceAccount: track-system-backend
#
# receives temporary credentials for the backend IAM role.
# ------------------------------------------------------------

resource "aws_eks_pod_identity_association" "backend" {
  cluster_name = aws_eks_cluster.main.name

  namespace       = var.kubernetes_namespace
  service_account = var.backend_service_account_name

  role_arn = aws_iam_role.backend_pod_identity.arn

  depends_on = [
    aws_eks_addon.pod_identity_agent,
    aws_iam_role_policy_attachment.backend_secrets_read
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-backend-pod-identity"
  }
}