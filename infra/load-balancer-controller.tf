# ============================================================
# AWS LOAD BALANCER CONTROLLER
# ============================================================


# ------------------------------------------------------------
# IAM Policy
#
# The policy document is the official IAM policy published
# by the AWS Load Balancer Controller project.
# ------------------------------------------------------------

resource "aws_iam_policy" "load_balancer_controller" {
  name = "${var.project_name}-${var.environment}-aws-load-balancer-controller"

  description = "IAM permissions required by the AWS Load Balancer Controller"

  policy = file(
    "${path.module}/policies/aws-load-balancer-controller-policy.json"
  )

  tags = {
    Name = "${var.project_name}-${var.environment}-aws-load-balancer-controller"
  }
}


# ------------------------------------------------------------
# Pod Identity IAM Role
# ------------------------------------------------------------

resource "aws_iam_role" "load_balancer_controller" {
  name = "${var.project_name}-${var.environment}-load-balancer-controller-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowEksPodIdentity"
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
    Name = "${var.project_name}-${var.environment}-load-balancer-controller-role"
  }
}


# ------------------------------------------------------------
# Attach Load Balancer Controller Policy
# ------------------------------------------------------------

resource "aws_iam_role_policy_attachment" "load_balancer_controller" {
  role       = aws_iam_role.load_balancer_controller.name
  policy_arn = aws_iam_policy.load_balancer_controller.arn
}


# ------------------------------------------------------------
# EKS Pod Identity Association
#
# The Helm deployment will later create/use:
#
# Namespace:
#   kube-system
#
# ServiceAccount:
#   aws-load-balancer-controller
# ------------------------------------------------------------

resource "aws_eks_pod_identity_association" "load_balancer_controller" {
  cluster_name = aws_eks_cluster.main.name

  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"

  role_arn = aws_iam_role.load_balancer_controller.arn

  depends_on = [
    aws_eks_addon.pod_identity_agent,
    aws_iam_role_policy_attachment.load_balancer_controller
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}-load-balancer-controller"
  }
}