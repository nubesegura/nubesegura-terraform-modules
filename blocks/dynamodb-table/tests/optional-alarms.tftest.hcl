# Optional throttle alarms.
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
  descriptor  = "history"
  hash_key    = "id"
  attributes = [
    { name = "id", type = "S" },
    { name = "record_type", type = "S" },
    { name = "occurred_at_id", type = "S" },
  ]
  global_secondary_indexes = [
    { name = "by-occurred-at", hash_key = "record_type", range_key = "occurred_at_id" },
  ]
  kms_key_arn            = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  point_in_time_recovery = false
  deletion_protection    = false
  contributor_insights   = false
}

run "no_alarms_and_no_topic" {
  command = plan

  variables {
    throttle_alarms = false
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.throttles) == 0 && length(output.effective_settings.alarm_names) == 0
    error_message = "no alarms"
  }
  assert {
    condition     = aws_dynamodb_table.this.name == "tb-useast2-demo-history-dev" && length(aws_dynamodb_table.this.global_secondary_index) == 1 && aws_dynamodb_table.this.server_side_encryption[0].enabled == true
    error_message = "the same table"
  }
}

run "alarms_need_a_topic" {
  command = plan

  expect_failures = [var.alarm_topic_arn]
}
