# ============================================================
# AMAZON RDS POSTGRESQL
# ============================================================


# ------------------------------------------------------------
# RDS DB Subnet Group
#
# The database is placed only in the two private subnets
# distributed across multiple Availability Zones.
# ------------------------------------------------------------

resource "aws_db_subnet_group" "postgres" {
  name = "${var.project_name}-${var.environment}-db-subnet-group"

  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name = "${var.project_name}-${var.environment}-db-subnet-group"
  }
}


# ------------------------------------------------------------
# PostgreSQL RDS Instance
# ------------------------------------------------------------

resource "aws_db_instance" "postgres" {
  identifier = "${var.project_name}-${var.environment}-postgres"

  # Database engine
  engine = "postgres"

  # Compute and storage
  instance_class        = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  # Application database
  db_name  = var.db_name
  username = var.db_username

  # Secure password retrieved ephemerally from Secrets Manager.
  password_wo = local.db_credentials.password

  # Increment this value only when intentionally rotating
  # the database password.
  password_wo_version = aws_secretsmanager_secret_version.db_credentials.secret_string_wo_version

  # Network
  db_subnet_group_name = aws_db_subnet_group.postgres.name

  vpc_security_group_ids = [
    aws_security_group.rds.id
  ]

  port                = 5432
  publicly_accessible = false

  # A single DB instance is sufficient for this training project.
  # The DB subnet group itself spans two Availability Zones.
  multi_az = false

  # Maintenance and backups
  auto_minor_version_upgrade = true
  backup_retention_period    = 1

  # Project/testing cleanup configuration
  deletion_protection = false
  skip_final_snapshot = true

  tags = {
    Name    = "${var.project_name}-${var.environment}-postgres"
    Service = "database"
  }
}