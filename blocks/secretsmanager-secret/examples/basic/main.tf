terraform {
  required_version = "~> 1.16"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.37.0, < 7.0.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      team-owner   = "demo-team"
      project-name = "demo"
      app-name     = "demo"
      repo-name    = "demo-repository"
      env-type     = "dev"
    }
  }
}

# Generated on every run and never stored; it is written only when secret_value_version changes.
ephemeral "aws_secretsmanager_random_password" "app" {
  password_length     = 32
  exclude_punctuation = true
}

locals {
  rotation_function_arn = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-rotation-dev"
}

# 1. The secret is created first and its ARN feeds the permission.
resource "aws_lambda_permission" "rotation" {
  statement_id  = "AllowSecretsManager"
  action        = "lambda:InvokeFunction"
  function_name = local.rotation_function_arn
  principal     = "secretsmanager.amazonaws.com"
  source_arn    = module.secret.secret_arn
}

# 2. The rotation gets the function ARN through this resource, so it is created after the permission. A
#    depends_on on the whole module would be a cycle.
resource "terraform_data" "rotation_function" {
  input = local.rotation_function_arn

  depends_on = [aws_lambda_permission.rotation]
}

module "secret" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  secret_value = jsonencode({ username = "demo_app", password = ephemeral.aws_secretsmanager_random_password.app.random_password })
  # With rotation: set it to null after the first apply. The plan then deletes only the version resource, not the
  # live value. Left in place, a much later plan could overwrite the rotated password (see the README).
  secret_value_version = 1

  rotation = {
    lambda_arn               = terraform_data.rotation_function.output
    automatically_after_days = 30
    duration                 = "4h"
  }
}
