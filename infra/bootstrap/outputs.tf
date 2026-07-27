# ============================================================
# TERRAFORM BACKEND OUTPUTS
# ============================================================

output "state_bucket_name" {
  description = "S3 bucket used to store the Terraform remote state."
  value       = aws_s3_bucket.terraform_state.bucket
}

output "state_bucket_arn" {
  description = "ARN of the Terraform state S3 bucket."
  value       = aws_s3_bucket.terraform_state.arn
}

output "dynamodb_lock_table_name" {
  description = "DynamoDB table used for Terraform state locking."
  value       = aws_dynamodb_table.terraform_locks.name
}

output "aws_account_id" {
  description = "AWS account ID used when creating the state bucket."
  value       = data.aws_caller_identity.current.account_id
}