# Key managed by S3 and given bucket name.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "site"
}

run "service_key_and_name" {
  command = plan

  variables {
    use_service_managed_key = true
    bucket_name             = "demo-site-bucket"
  }

  assert {
    condition     = aws_s3_bucket.this.bucket == "demo-site-bucket" && output.effective_settings.sse_algorithm == "AES256" && one(aws_s3_bucket_server_side_encryption_configuration.this.rule).bucket_key_enabled && output.effective_settings.public_access_block
    error_message = "given name, AES256, still private"
  }
}

run "rejects_no_key_without_the_opt_out" {
  command = plan

  expect_failures = [var.kms_key_arn]
}

run "rejects_key_with_the_opt_out" {
  command = plan

  variables {
    use_service_managed_key = true
    kms_key_arn             = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.kms_key_arn]
}
