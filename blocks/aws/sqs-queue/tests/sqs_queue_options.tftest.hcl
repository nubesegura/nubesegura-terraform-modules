# Optional inputs of the queue: policy id, senders by pattern and alarm settings.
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
  descriptor  = "app-dlq"
  kms_key_id  = "00000000-0000-0000-0000-000000000000"
}

run "account_senders_and_alarm" {
  command = plan

  variables {
    policy_id               = "DeadLetterPolicy"
    allow_account_rules     = true
    allow_account_schedules = true
    alarm = {
      topic_arn           = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
      description         = "A message reached the dead-letter queue"
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 1
    }
  }

  assert {
    condition     = jsondecode(aws_sqs_queue_policy.this.policy).Id == "DeadLetterPolicy" && [for s in jsondecode(aws_sqs_queue_policy.this.policy).Statement : s.Sid] == ["AllowEventBridgeRules", "AllowSchedulerSchedules", "DenyInsecureTransport"]
    error_message = "policy id and statements"
  }
  assert {
    condition = [for s in slice(jsondecode(aws_sqs_queue_policy.this.policy).Statement, 0, 2) : [s.Principal.Service, s.Condition]] == [
      ["events.amazonaws.com", { StringEquals = { "aws:SourceAccount" = "000000000000" }, ArnLike = { "aws:SourceArn" = "arn:aws:events:us-east-2:000000000000:rule/*" } }],
      ["scheduler.amazonaws.com", { StringEquals = { "aws:SourceAccount" = "000000000000" }, ArnLike = { "aws:SourceArn" = "arn:aws:scheduler:us-east-2:000000000000:schedule/*" } }],
    ]
    error_message = "rules and schedules with source account and ARN pattern"
  }
  assert {
    condition     = aws_cloudwatch_metric_alarm.not_empty[0].comparison_operator == "GreaterThanOrEqualToThreshold" && aws_cloudwatch_metric_alarm.not_empty[0].threshold == 1
    error_message = "comparison and threshold of the input"
  }
}

run "no_id_by_default" {
  command = plan

  assert {
    condition     = !contains(keys(jsondecode(aws_sqs_queue_policy.this.policy)), "Id")
    error_message = "no Id unless one is given"
  }
}
