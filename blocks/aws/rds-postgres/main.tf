locals {
  suffix = "${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  name   = "rds-${local.suffix}"

  # RDS fixes the path of the exported log groups; they are created here so that they have a retention.
  engine_logs = var.export_engine_logs ? toset(["postgresql", "upgrade"]) : toset([])
}

resource "aws_db_subnet_group" "this" {
  name        = "dbsg-${local.suffix}"
  description = "Private subnets of ${local.name}"
  subnet_ids  = var.subnet_ids
}

resource "aws_db_parameter_group" "this" {
  name        = "dbpg-${local.suffix}"
  family      = "postgres${var.engine_major_version}"
  description = "${local.name}: TLS required"

  parameter {
    name  = "rds.force_ssl"
    value = "1"
    # RDS reports this method back; the provider default "immediate" would plan the same change on every run.
    apply_method = "pending-reboot"
  }
}

resource "aws_cloudwatch_log_group" "engine" {
  for_each = local.engine_logs

  name              = "/aws/rds/instance/${local.name}/${each.key}"
  retention_in_days = var.log_retention_days
}

resource "aws_db_instance" "this" {
  identifier     = local.name
  engine         = "postgres"
  instance_class = var.instance_class

  # A major number only: with automatic minor upgrades the provider does not plan a change after an upgrade.
  engine_version             = var.engine_major_version
  auto_minor_version_upgrade = true

  storage_type      = "gp3"
  allocated_storage = var.allocated_storage
  storage_encrypted = true
  kms_key_id        = var.kms_key_arn

  db_name                = var.db_name
  port                   = var.port
  multi_az               = var.multi_az
  publicly_accessible    = false
  db_subnet_group_name   = aws_db_subnet_group.this.name
  parameter_group_name   = aws_db_parameter_group.this.name
  vpc_security_group_ids = var.security_group_ids

  # No password argument: RDS creates the master secret and keeps it in Secrets Manager.
  username                            = var.master_username
  manage_master_user_password         = true
  master_user_secret_kms_key_id       = var.kms_key_arn
  iam_database_authentication_enabled = false

  enabled_cloudwatch_logs_exports = local.engine_logs

  backup_retention_period   = var.backup_retention_days
  copy_tags_to_snapshot     = true
  delete_automated_backups  = var.delete_automated_backups
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : coalesce(var.final_snapshot_identifier, "${local.name}-final")
  apply_immediately         = var.apply_immediately

  # Otherwise RDS creates the log groups first, without retention.
  depends_on = [aws_cloudwatch_log_group.engine]

  lifecycle {
    precondition {
      condition     = length(local.name) <= 63
      error_message = "the instance identifier is longer than 63 characters: shorten context or descriptor."
    }
  }
}

# Managed rotation: no function. The first rotation happens at the first scheduled date, not at creation.
resource "aws_secretsmanager_secret_rotation" "master" {
  secret_id          = aws_db_instance.this.master_user_secret[0].secret_arn
  rotate_immediately = false

  rotation_rules {
    automatically_after_days = var.master_rotation_days
  }
}
