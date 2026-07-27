# ============================================================
# TERRAFORM REMOTE STATE BOOTSTRAP
# ============================================================


# ------------------------------------------------------------
# AWS Account Information
#
# The AWS account ID is used in the S3 bucket name so the
# bucket name is globally unique.
# ------------------------------------------------------------

data "aws_caller_identity" "current" {}


# ------------------------------------------------------------
# Naming
# ------------------------------------------------------------

locals {
  state_bucket_name = "${var.project_name}-${var.environment}-tfstate-${data.aws_caller_identity.current.account_id}-${var.aws_region}"

  lock_table_name = "${var.project_name}-${var.environment}-terraform-locks"
}


# ============================================================
# S3 TERRAFORM STATE BUCKET
# ============================================================

resource "aws_s3_bucket" "terraform_state" {
  bucket = local.state_bucket_name

  tags = {
    Name = local.state_bucket_name
  }
}


# ------------------------------------------------------------
# Enable Versioning
#
# Keeps previous Terraform state versions so state can be
# recovered after accidental modifications or deletions.
# ------------------------------------------------------------

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}


# ------------------------------------------------------------
# Server-Side Encryption
# ------------------------------------------------------------

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}


# ------------------------------------------------------------
# Block All Public Access
#
# Terraform state can contain sensitive infrastructure data,
# so the state bucket must never be publicly accessible.
# ------------------------------------------------------------

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# ============================================================
# DYNAMODB TERRAFORM STATE LOCK TABLE
# ============================================================

resource "aws_dynamodb_table" "terraform_locks" {
  name         = local.lock_table_name
  billing_mode = "PAY_PER_REQUEST"

  hash_key = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Name = local.lock_table_name
  }
}