# ============================================================
# TERRAFORM BACKEND BOOTSTRAP VARIABLES
# ============================================================

variable "aws_region" {
  description = "AWS region for the Terraform state infrastructure."
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  default     = "track-system"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}