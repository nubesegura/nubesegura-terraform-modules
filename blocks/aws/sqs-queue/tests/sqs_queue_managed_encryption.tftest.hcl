# Encryption managed by SQS: no key, no reuse period, and exactly one of the two encryption inputs.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_region" {
    defaults = { region = "us-east-2" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "orders"
}

run "managed_encryption" {
  command = plan

  variables {
    sqs_managed_encryption = true
  }

  assert {
    condition     = aws_sqs_queue.this.sqs_managed_sse_enabled && aws_sqs_queue.this.kms_master_key_id == null && local.kms_reuse_seconds == null
    error_message = "managed encryption without key or reuse period"
  }
  assert {
    condition     = output.effective_settings.kms_key_id == null && output.effective_settings.kms_reuse_seconds == null
    error_message = "settings report no key"
  }
}

run "both_encryptions_are_refused" {
  command = plan

  variables {
    sqs_managed_encryption = true
    kms_key_id             = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.kms_key_id]
}

run "no_encryption_is_refused" {
  command = plan

  expect_failures = [var.kms_key_id]
}
