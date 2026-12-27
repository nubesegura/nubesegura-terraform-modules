# Optional inputs of the function: role suffix and trust, VPC, dead-letter queue, no alias and alarm choice.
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
  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  service                   = "scheduler"
  runtime                   = "python3.14"
  architecture              = "arm64"
  memory_mb                 = 128
  timeout_s                 = 300
  tracing                   = false
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  alarm_topic_arn           = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
  artifact = {
    bucket     = "example-artifacts"
    key        = "functions/scheduler.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }
}

run "role_vpc_and_dead_letter" {
  command = plan

  variables {
    role_name_suffix     = "fnc"
    trust_source_account = true
    vpc = {
      subnet_ids         = ["subnet-00000000000000000"]
      security_group_ids = ["sg-00000000000000000"]
    }
    dead_letter = {
      queue_arn   = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-dlq-dev"
      kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
    }
  }

  assert {
    condition     = aws_iam_role.this.name == "iamr-useast2-demo-scheduler-fnc-dev" && aws_iam_role_policy.this.name == "iamp-useast2-demo-scheduler-fnc-dev" && aws_lambda_function.this.function_name == "fnc-useast2-demo-scheduler-dev"
    error_message = "suffix on role and policy names only"
  }
  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition == { StringEquals = { "aws:SourceAccount" = "000000000000" } }
    error_message = "source account in the trust"
  }
  assert {
    condition     = one(aws_lambda_function.this.vpc_config).subnet_ids == toset(["subnet-00000000000000000"]) && one(aws_lambda_function.this.dead_letter_config).target_arn == "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-dlq-dev"
    error_message = "VPC and dead-letter settings"
  }
  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Sid] == ["WriteOwnLogs", "VpcNetworkInterfaces", "SendFailedInvocationsToDeadLetterQueue", "UseEnvironmentKeyForQueue"]
    error_message = "only the statements the settings need"
  }
  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[3].Condition == { StringEquals = { "kms:ViaService" = "sqs.us-east-2.amazonaws.com" } }
    error_message = "queue key only through SQS"
  }
}

run "without_alias_one_alarm" {
  command = plan

  variables {
    create_alias = false
    alarms       = { errors = { period = 300, threshold = 1, comparison_operator = "GreaterThanOrEqualToThreshold" } }
    sqs_source = {
      queue_arn                 = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-jobs-dev"
      batch_size                = 1
      maximum_concurrency       = 2
      maximum_batching_window_s = 0
    }
  }

  assert {
    condition     = length(aws_lambda_alias.live) == 0 && aws_lambda_function.this.publish == false && output.alias_arn == null && output.alias_invoke_arn == null
    error_message = "no alias, no versions, null outputs"
  }
  assert {
    condition     = keys(aws_cloudwatch_metric_alarm.this) == ["errors"] && aws_cloudwatch_metric_alarm.this["errors"].period == 300 && aws_cloudwatch_metric_alarm.this["errors"].threshold == 1
    error_message = "only the errors alarm, with its period and threshold"
  }
  assert {
    condition     = aws_cloudwatch_metric_alarm.this["errors"].dimensions == tomap({ FunctionName = "fnc-useast2-demo-scheduler-dev" }) && aws_cloudwatch_metric_alarm.this["errors"].alarm_description == "Errors of scheduler"
    error_message = "alarm on the function, not on an alias"
  }
  assert {
    condition     = length(aws_lambda_event_source_mapping.queue) == 1
    error_message = "the queue mapping works without an alias"
  }
}

run "unknown_alarm_key_is_rejected" {
  command = plan

  variables {
    alarms = { duration = {} }
  }

  expect_failures = [var.alarms]
}

run "role_descriptor_replaces_the_service_segment" {
  command = plan

  variables {
    role_descriptor = "nat-fnc"
  }

  assert {
    condition     = aws_iam_role.this.name == "iamr-useast2-demo-nat-fnc-dev" && aws_iam_role_policy.this.name == "iamp-useast2-demo-nat-fnc-dev" && aws_lambda_function.this.function_name == "fnc-useast2-demo-scheduler-dev"
    error_message = "descriptor on role and policy names only"
  }
}

run "role_descriptor_with_suffix_is_refused" {
  command = plan

  variables {
    role_descriptor  = "nat-fnc"
    role_name_suffix = "fnc"
  }

  expect_failures = [var.role_descriptor]
}
