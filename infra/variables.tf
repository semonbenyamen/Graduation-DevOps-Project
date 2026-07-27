# ============================================================
# GENERAL VARIABLES
# ============================================================

variable "aws_region" {
  description = "AWS region where the infrastructure will be deployed."
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Project name used for resource naming and tagging."
  type        = string
  default     = "track-system"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}


# ============================================================
# NETWORK VARIABLES
# ============================================================

variable "vpc_cidr" {
  description = "CIDR block for the custom VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the two public subnets."
  type        = list(string)

  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2
    error_message = "At least two public subnet CIDR blocks must be provided."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for the two private subnets."
  type        = list(string)

  default = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "At least two private subnet CIDR blocks must be provided."
  }
}


# ============================================================
# RDS POSTGRESQL VARIABLES
# ============================================================

variable "db_name" {
  description = "Name of the PostgreSQL application database."
  type        = string
  default     = "LeaveTrackDB"
}

variable "db_username" {
  description = "Master username for the PostgreSQL database."
  type        = string
  default     = "trackadmin"
}

variable "db_instance_class" {
  description = "RDS PostgreSQL instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Initial allocated storage for PostgreSQL in GB."
  type        = number
  default     = 20
}


# ============================================================
# EKS VARIABLES
# ============================================================

variable "eks_node_instance_type" {
  description = "EC2 instance type used by the EKS managed worker nodes."
  type        = string
  default     = "t3.medium"
}

variable "eks_desired_nodes" {
  description = "Desired number of EKS worker nodes."
  type        = number
  default     = 2
}

variable "eks_min_nodes" {
  description = "Minimum number of EKS worker nodes."
  type        = number
  default     = 2
}

variable "eks_max_nodes" {
  description = "Maximum number of EKS worker nodes."
  type        = number
  default     = 3
}