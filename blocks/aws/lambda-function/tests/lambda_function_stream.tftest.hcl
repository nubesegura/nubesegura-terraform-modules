# Optional description, log group key and stream trigger.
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

run "description_log_key_and_stream" {
  command = plan

  variables {
    create_alias          = false
    description           = "Publishes changes"
    log_group_kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
    stream_source = {
      stream_arn             = "arn:aws:dynamodb:us-east-2:000000000000:table/tb-useast2-demo-history-dev/stream/2026-01-01T00:00:00.000"
      batch_size             = 10
      maximum_retry_attempts = 3
      filter_patterns        = ["{\"eventName\":[\"INSERT\"]}"]
      failure_queue_arn      = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-dlq-dev"
    }
  }

  assert {
    condition     = aws_lambda_function.this.description == "Publishes changes" && aws_cloudwatch_log_group.this.kms_key_id == var.log_group_kms_key_arn
    error_message = "description and log group key"
  }
  assert {
    condition     = aws_lambda_event_source_mapping.stream[0].starting_position == "LATEST" && aws_lambda_event_source_mapping.stream[0].bisect_batch_on_function_error && aws_lambda_event_source_mapping.stream[0].function_response_types == toset(["ReportBatchItemFailures"])
    error_message = "stream defaults and partial batch failures"
  }
  assert {
    condition     = length(one(aws_lambda_event_source_mapping.stream[0].filter_criteria).filter) == 1 && one(one(aws_lambda_event_source_mapping.stream[0].destination_config).on_failure).destination_arn == var.stream_source.failure_queue_arn
    error_message = "filter and failure destination"
  }
}

run "stream_targets_the_alias" {
  command = plan

  override_resource {
    target          = aws_lambda_alias.live
    values          = { arn = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-scheduler-dev:live" }
    override_during = plan
  }

  variables {
    stream_source = {
      stream_arn             = "arn:aws:dynamodb:us-east-2:000000000000:table/tb-useast2-demo-history-dev/stream/2026-01-01T00:00:00.000"
      batch_size             = 10
      maximum_retry_attempts = 3
    }
  }

  assert {
    condition     = aws_lambda_event_source_mapping.stream[0].function_name == "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-scheduler-dev:live"
    error_message = "the mapping uses the alias by default"
  }
}
