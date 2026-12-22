mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
}

run "defaults_without_value_or_rotation" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret.this.name == "sm-useast2-demo-app-dev" && aws_secretsmanager_secret.this.kms_key_id == var.kms_key_arn
    error_message = "name by formula and caller key"
  }
  assert {
    condition     = aws_secretsmanager_secret.this.recovery_window_in_days == 30
    error_message = "5.6: 30 days of recovery"
  }
  assert {
    condition     = aws_secretsmanager_secret_policy.this.block_public_policy && jsondecode(aws_secretsmanager_secret_policy.this.policy).Statement[0].Effect == "Deny" && jsondecode(aws_secretsmanager_secret_policy.this.policy).Statement[0].Condition.Bool["aws:SecureTransport"] == "false"
    error_message = "5.4: TLS only, public policies blocked"
  }
  assert {
    condition     = length(aws_secretsmanager_secret_version.this) == 0 && length(aws_secretsmanager_secret_rotation.this) == 0
    error_message = "5.2: no value and no rotation unless asked"
  }
}

run "value_rotation_and_switches" {
  command = apply

  variables {
    secret_value            = "not-a-real-value"
    secret_value_version    = 1
    recovery_window_in_days = 0
    rotation = {
      lambda_arn          = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-rotation-dev"
      schedule_expression = "cron(0 14 1,4,7 * ? *)"
      duration            = "8h"
    }
    policy_statements = [{
      sid        = "AllowReader"
      principals = { AWS = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-reader-dev"] }
      actions    = ["secretsmanager:GetSecretValue"]
    }]
  }

  override_resource {
    target = aws_secretsmanager_secret.this
    values = { arn = "arn:aws:secretsmanager:us-east-2:000000000000:secret:sm-useast2-demo-app-dev-abc123" }
  }

  assert {
    condition     = nonsensitive(aws_secretsmanager_secret_version.this[0].secret_string == null) && aws_secretsmanager_secret_version.this[0].secret_string_wo_version == 1
    error_message = "5.1: the value goes only through the write-only argument"
  }
  assert {
    condition     = aws_secretsmanager_secret_rotation.this[0].rotate_immediately == false && one(aws_secretsmanager_secret_rotation.this[0].rotation_rules).schedule_expression == "cron(0 14 1,4,7 * ? *)" && one(aws_secretsmanager_secret_rotation.this[0].rotation_rules).duration == "8h"
    error_message = "5.5: schedule and window, not at creation"
  }
  assert {
    condition     = jsondecode(aws_secretsmanager_secret_policy.this.policy).Statement[1].Sid == "AllowReader"
    error_message = "5.4: added statement"
  }
  assert {
    condition     = aws_secretsmanager_secret.this.recovery_window_in_days == 0
    error_message = "5.6: dev switch"
  }
}

run "deny_with_empty_condition_is_refused" {
  command = plan

  variables {
    policy_statements = [{
      sid        = "DenyAll"
      effect     = "Deny"
      principals = { AWS = ["*"] }
      actions    = ["secretsmanager:*"]
      condition  = { Bool = {} }
    }]
  }

  expect_failures = [var.policy_statements]
}
