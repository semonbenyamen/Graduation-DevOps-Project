# ============================================================
# AWS SECRETS MANAGER
# ============================================================


# ------------------------------------------------------------
# Generate a secure database password.
# ------------------------------------------------------------

ephemeral "random_password" "db_password" {
  length  = 24
  special = true

  override_special = "!#$%&*()-_=+[]{}<>:?"
}


# ------------------------------------------------------------
# Generate a secure JWT secret for the backend.
# ------------------------------------------------------------

ephemeral "random_password" "jwt_secret" {
  length  = 48
  special = true

  override_special = "!#$%&*()-_=+[]{}<>:?"
}


# ------------------------------------------------------------
# Secrets Manager Secret
# ------------------------------------------------------------

resource "aws_secretsmanager_secret" "db_credentials" {
  name        = "${var.project_name}/${var.environment}/database"
  description = "Runtime credentials for the Track System backend"

  recovery_window_in_days = 0

  tags = {
    Name    = "${var.project_name}-${var.environment}-backend-secret"
    Service = "backend"
  }
}


# ------------------------------------------------------------
# Store database credentials and JWT secret.
# ------------------------------------------------------------

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id

  secret_string_wo = jsonencode({
    username  = var.db_username
    password  = ephemeral.random_password.db_password.result
    dbname    = var.db_name
    engine    = "postgres"
    port      = 5432
    jwtSecret = ephemeral.random_password.jwt_secret.result
  })

  secret_string_wo_version = 1
}


# ------------------------------------------------------------
# Retrieve the secret ephemerally for RDS creation.
# ------------------------------------------------------------

ephemeral "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret_version.db_credentials.secret_id
}


locals {
  db_credentials = jsondecode(
    ephemeral.aws_secretsmanager_secret_version.db_credentials.secret_string
  )
}