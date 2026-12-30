# Optional sort key, stream and expiry.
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
  context                = "demo"
  region_code            = "useast2"
  env_type               = "dev"
  descriptor             = "history"
  hash_key               = "id"
  attributes             = [{ name = "id", type = "S" }, { name = "at", type = "S" }]
  kms_key_arn            = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  point_in_time_recovery = false
  deletion_protection    = false
  contributor_insights   = false
  throttle_alarms        = false
}

run "sort_key_stream_and_expiry" {
  command = plan

  variables {
    range_key        = "at"
    stream_view_type = "NEW_IMAGE"
    ttl_attribute    = "expires_at"
  }

  assert {
    condition     = aws_dynamodb_table.this.range_key == "at" && aws_dynamodb_table.this.stream_enabled && aws_dynamodb_table.this.stream_view_type == "NEW_IMAGE" && one(aws_dynamodb_table.this.ttl).attribute_name == "expires_at"
    error_message = "sort key, stream and expiry set"
  }
}

run "no_stream_no_arn" {
  command = plan

  assert {
    condition     = output.stream_arn == null
    error_message = "no stream ARN without a stream"
  }
}

run "rejects_unknown_range_key" {
  command = plan

  variables {
    range_key = "missing"
  }

  expect_failures = [var.range_key]
}
