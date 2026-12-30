# Optional inputs of the topic: policy id and publishers by pattern.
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
  descriptor  = "app-alerts"
  kms_key_id  = "00000000-0000-0000-0000-000000000000"
}

run "account_publishers" {
  command = plan

  variables {
    policy_id            = "AlertsPolicy"
    allow_account_alarms = true
    allow_account_rules  = true
  }

  assert {
    condition     = jsondecode(aws_sns_topic_policy.this.policy).Id == "AlertsPolicy" && [for s in jsondecode(aws_sns_topic_policy.this.policy).Statement : s.Sid] == ["AllowCloudWatchAlarms", "AllowEventBridgeRules", "DenyInsecureTransport"]
    error_message = "policy id and statements"
  }
  assert {
    condition = [for s in slice(jsondecode(aws_sns_topic_policy.this.policy).Statement, 0, 2) : s.Condition] == [
      { StringEquals = { "aws:SourceAccount" = "000000000000" }, ArnLike = { "aws:SourceArn" = "arn:aws:cloudwatch:us-east-2:000000000000:alarm:*" } },
      { StringEquals = { "aws:SourceAccount" = "000000000000" }, ArnLike = { "aws:SourceArn" = "arn:aws:events:us-east-2:000000000000:rule/*" } },
    ]
    error_message = "source account and ARN pattern on both"
  }
}

run "one_alarms_statement_only" {
  command = plan

  variables {
    allow_account_alarms    = true
    allow_cloudwatch_alarms = true
  }

  expect_failures = [var.allow_account_alarms]
}
