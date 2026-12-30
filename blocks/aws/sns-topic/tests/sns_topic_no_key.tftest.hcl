# Opt-out of the customer key.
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
  descriptor  = "notices"
}

run "no_key_keeps_tls_only" {
  command = plan

  variables {
    disable_kms_encryption = true
  }

  assert {
    condition     = aws_sns_topic.this.kms_master_key_id == null && contains(output.effective_settings.policy_sids, "DenyInsecureTransport")
    error_message = "no key, TLS still required"
  }
}

run "rejects_no_key_without_the_opt_out" {
  command = plan

  expect_failures = [var.kms_key_id]
}

run "rejects_key_with_the_opt_out" {
  command = plan

  variables {
    disable_kms_encryption = true
    kms_key_id             = "00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.kms_key_id]
}
