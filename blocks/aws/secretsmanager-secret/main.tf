locals {
  secret_name = "sm-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"

  deny_statements = [{
    Sid       = "DenyInsecureTransport"
    Effect    = "Deny"
    Principal = "*"
    Action    = "secretsmanager:*"
    Resource  = "*"
    Condition = { Bool = { "aws:SecureTransport" = "false" } }
  }]
  caller_statements = [for s in var.policy_statements : merge(
    {
      Sid       = s.sid
      Effect    = s.effect
      Principal = s.principals
      Action    = s.actions
      Resource  = s.resources
    },
    length(s.condition) == 0 ? {} : { Condition = s.condition },
  )]
}

resource "aws_secretsmanager_secret" "this" {
  name                    = local.secret_name
  description             = var.description == null ? "Secret ${var.descriptor} of ${var.context} (${var.env_type})" : var.description
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_policy" "this" {
  secret_arn          = aws_secretsmanager_secret.this.arn
  block_public_policy = true

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = concat(local.deny_statements, local.caller_statements)
  })
}

# Managed only while a version is given: an ephemeral value cannot decide how many resources exist. No
# version_stages, so the labels that rotation moves are left alone.
resource "aws_secretsmanager_secret_version" "this" {
  count = var.secret_value_version == null ? 0 : 1

  secret_id                = aws_secretsmanager_secret.this.id
  secret_string_wo         = var.secret_value
  secret_string_wo_version = var.secret_value_version
}

resource "aws_secretsmanager_secret_rotation" "this" {
  count = var.rotation == null ? 0 : 1

  secret_id           = aws_secretsmanager_secret.this.id
  rotation_lambda_arn = var.rotation.lambda_arn
  rotate_immediately  = var.rotation.rotate_immediately

  rotation_rules {
    automatically_after_days = var.rotation.automatically_after_days
    schedule_expression      = var.rotation.schedule_expression
    duration                 = var.rotation.duration
  }

  # The function reads the current value, so the value and the policy are in place first.
  depends_on = [aws_secretsmanager_secret_version.this, aws_secretsmanager_secret_policy.this]
}
