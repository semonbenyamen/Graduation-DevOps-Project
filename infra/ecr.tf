# ============================================================
# AMAZON ELASTIC CONTAINER REGISTRY (ECR)
# ============================================================


# ------------------------------------------------------------
# Frontend ECR Repository
# Stores the production Docker images for the React/Nginx
# frontend application.
# ------------------------------------------------------------

resource "aws_ecr_repository" "frontend" {
  name                 = "${var.project_name}-frontend"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name    = "${var.project_name}-frontend"
    Service = "frontend"
  }
}


# ------------------------------------------------------------
# Backend ECR Repository
# Stores the production Docker images for the Node.js
# backend application.
# ------------------------------------------------------------

resource "aws_ecr_repository" "backend" {
  name                 = "${var.project_name}-backend"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name    = "${var.project_name}-backend"
    Service = "backend"
  }
}