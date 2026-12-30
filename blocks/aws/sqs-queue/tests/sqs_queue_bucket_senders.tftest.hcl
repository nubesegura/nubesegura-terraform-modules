# S3 bucket senders and long polling, and the values of a caller that uses neither.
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
  descriptor  = "ingest"
  kms_key_id  = "alias/kms-useast2-demo-data-dev"
}

run "without_the_new_inputs_nothing_changes" {
  command = plan

  assert {
    condition     = aws_sqs_queue.this.receive_wait_time_seconds == 0 && output.effective_settings.receive_wait_seconds == 0
    error_message = "no long polling: the provider default"
  }
  assert {
    condition = jsondecode(aws_sqs_queue_policy.this.policy) == {
      Version = "2012-10-17"
      Statement = [{
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "sqs:*"
        Resource  = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-ingest-dev"
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      }]
    }
    error_message = "the policy holds only the TLS deny, as before"
  }
}

run "buckets_and_long_polling" {
  command = plan

  variables {
    receive_wait_seconds = 20
    allow_bucket_arns    = ["arn:aws:s3:::bckt-useast2-demo-ingest-dev", "arn:aws:s3:::bckt-useast2-demo-other-dev"]
  }

  assert {
    condition     = aws_sqs_queue.this.receive_wait_time_seconds == 20 && output.effective_settings.receive_wait_seconds == 20
    error_message = "long polling of 20 seconds"
  }
  assert {
    condition     = output.effective_settings.policy_sids == ["AllowS3BucketNotifications", "DenyInsecureTransport"]
    error_message = "the bucket statement goes before the TLS deny"
  }
  assert {
    condition = (
      jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Effect == "Allow" &&
      jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Principal == { Service = "s3.amazonaws.com" } &&
      jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Action == "sqs:SendMessage" &&
      jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Resource == "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-ingest-dev"
    )
    error_message = "S3 may only send to this queue"
  }
  assert {
    condition     = jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Condition.ArnEquals == { "aws:SourceArn" = ["arn:aws:s3:::bckt-useast2-demo-ingest-dev", "arn:aws:s3:::bckt-useast2-demo-other-dev"] }
    error_message = "only the listed buckets (aws:SourceArn)"
  }
  assert {
    condition     = jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Condition.StringEquals == { "aws:SourceAccount" = "000000000000" }
    error_message = "only this account (aws:SourceAccount)"
  }
}

run "wildcard_bucket_arn_is_refused" {
  command = plan

  variables {
    allow_bucket_arns = ["arn:aws:s3:::bckt-useast2-demo-*"]
  }

  expect_failures = [var.allow_bucket_arns]
}

run "object_arn_is_refused" {
  command = plan

  variables {
    allow_bucket_arns = ["arn:aws:s3:::bckt-useast2-demo-ingest-dev/incoming"]
  }

  expect_failures = [var.allow_bucket_arns]
}

run "reserved_sid_is_refused" {
  command = plan

  variables {
    allow_bucket_arns = ["arn:aws:s3:::bckt-useast2-demo-ingest-dev"]
    allow_rules       = [{ sid = "AllowS3BucketNotifications", rule_arn = "arn:aws:events:us-east-2:000000000000:rule/x" }]
  }

  expect_failures = [var.allow_bucket_arns]
}

run "wait_over_twenty_is_refused" {
  command = plan

  variables {
    receive_wait_seconds = 21
  }

  expect_failures = [var.receive_wait_seconds]
}

run "negative_wait_is_refused" {
  command = plan

  variables {
    receive_wait_seconds = -1
  }

  expect_failures = [var.receive_wait_seconds]
}

run "fractional_wait_is_refused" {
  command = plan

  variables {
    receive_wait_seconds = 1.5
  }

  expect_failures = [var.receive_wait_seconds]
}
