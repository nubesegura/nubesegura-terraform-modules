# Optional inputs: JSON pattern, role, ECS task target, input transformer and the ARN of the default bus.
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
  context         = "demo"
  region_code     = "useast2"
  env_type        = "dev"
  bus_name        = "default"
  name_descriptor = "ingest"
  description     = "Starts the ingestion task"
  target = {
    id          = "ingest-task"
    arn         = "arn:aws:ecs:us-east-2:000000000000:cluster/ecs-useast2-demo-dev"
    max_age     = 3600
    max_retries = 3
    dlq_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-dlq-dev"
  }
}

run "ecs_task_with_wildcard_pattern_and_transformer" {
  command = plan

  variables {
    event_pattern_json = "{\"source\":[\"aws.s3\"],\"detail-type\":[\"Object Created\"],\"detail\":{\"object\":{\"key\":[{\"wildcard\":\"incoming/*.csv\"}]}}}"
    target_role_arn    = "arn:aws:iam::000000000000:role/iamr-useast2-demo-events-dev"
    ecs_target = {
      task_definition_arn     = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ingest-dev:1"
      subnet_ids              = ["subnet-000000000000a", "subnet-000000000000b"]
      security_group_ids      = ["sg-000000000000a"]
      propagate_tags          = "TASK_DEFINITION"
      enable_ecs_managed_tags = true
      tags                    = { purpose = "ingest" }
    }
    input_transformer = {
      input_paths    = { bucket = "$.detail.bucket.name", key = "$.detail.object.key" }
      input_template = "{\"containerOverrides\":[{\"name\":\"ingest\",\"environment\":[{\"name\":\"INGEST_BUCKET\",\"value\":<bucket>},{\"name\":\"INGEST_KEY\",\"value\":<key>}]}]}"
    }
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail.object.key[0].wildcard == "incoming/*.csv"
    error_message = "nested JSON pattern"
  }
  assert {
    condition     = aws_cloudwatch_event_target.this.role_arn == var.target_role_arn && aws_cloudwatch_event_target.this.ecs_target[0].task_count == 1 && aws_cloudwatch_event_target.this.ecs_target[0].launch_type == "FARGATE" && aws_cloudwatch_event_target.this.ecs_target[0].platform_version == "LATEST"
    error_message = "role and Fargate task with one copy on the latest platform"
  }
  assert {
    condition     = aws_cloudwatch_event_target.this.ecs_target[0].network_configuration[0].assign_public_ip == false && length(aws_cloudwatch_event_target.this.ecs_target[0].network_configuration[0].subnets) == 2
    error_message = "private network by default"
  }
  assert {
    condition     = aws_cloudwatch_event_target.this.ecs_target[0].propagate_tags == "TASK_DEFINITION" && aws_cloudwatch_event_target.this.ecs_target[0].enable_ecs_managed_tags && aws_cloudwatch_event_target.this.ecs_target[0].tags.purpose == "ingest"
    error_message = "task tags"
  }
  assert {
    condition     = aws_cloudwatch_event_target.this.input_transformer[0].input_paths.key == "$.detail.object.key" && strcontains(aws_cloudwatch_event_target.this.input_transformer[0].input_template, "<bucket>")
    error_message = "input transformer"
  }
  assert {
    condition     = output.rule_arn == "arn:aws:events:us-east-2:000000000000:rule/evr-useast2-demo-ingest-dev"
    error_message = "default bus: no bus segment in the ARN"
  }
}

run "or_pattern_prefix_and_public_ip_switch" {
  command = plan

  variables {
    event_pattern_json = "{\"source\":[\"aws.ecs\"],\"detail\":{\"$or\":[{\"containers\":{\"exitCode\":[{\"anything-but\":0}]}},{\"stopCode\":[{\"prefix\":\"TaskFailed\"}]}]}}"
    target_role_arn    = "arn:aws:iam::000000000000:role/iamr-useast2-demo-events-dev"
    ecs_target = {
      task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ingest-dev:1"
      subnet_ids          = ["subnet-000000000000a"]
      security_group_ids  = ["sg-000000000000a"]
      assign_public_ip    = true
    }
  }

  assert {
    condition     = length(jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail["$or"]) == 2 && aws_cloudwatch_event_target.this.ecs_target[0].network_configuration[0].assign_public_ip
    error_message = "$or pattern and public address switch"
  }
}

run "both_pattern_forms_are_rejected" {
  command = plan

  variables {
    event_pattern      = { source = ["a"] }
    event_pattern_json = "{\"source\":[\"a\"]}"
  }

  expect_failures = [var.event_pattern_json]
}

run "no_pattern_is_rejected" {
  command = plan

  expect_failures = [var.event_pattern_json]
}

run "ecs_task_without_role_is_rejected" {
  command = plan

  variables {
    event_pattern = { source = ["a"] }
    ecs_target = {
      task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/t:1"
      subnet_ids          = ["subnet-000000000000a"]
      security_group_ids  = ["sg-000000000000a"]
    }
  }

  expect_failures = [var.ecs_target]
}
