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
  descriptor  = "app"

  function_arn              = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-app-nat-scheduler-dev"
  off_schedule              = "cron(0 22 * * ? *)"
  on_schedule               = "cron(0 8 * * ? *)"
  time_zone                 = "Etc/UTC"
  dead_letter_queue_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-nat-dlq-dev"
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  public_subnet_id          = "subnet-0a"
  eip_allocation_id         = "eipalloc-0a"
  private_route_table_id    = "rtb-0a"
  nat_gateway_tags          = { team-owner = "demo-team", project-name = "demo", app-name = "demo", repo-name = "demo-repository", env-type = "dev" }
}

run "schedules_and_role" {
  command = plan

  assert {
    condition     = [for k, s in aws_scheduler_schedule.this : "${s.name} ${s.state} ${s.schedule_expression_timezone} ${s.target[0].input}"] == ["evs-useast2-demo-app-nat-off-dev ENABLED Etc/UTC {\"action\":\"off\"}", "evs-useast2-demo-app-nat-on-dev ENABLED Etc/UTC {\"action\":\"on\"}"]
    error_message = "off and on schedules"
  }
  assert {
    condition     = alltrue([for s in aws_scheduler_schedule.this : s.target[0].retry_policy[0].maximum_retry_attempts == 2 && s.target[0].retry_policy[0].maximum_event_age_in_seconds == 3600 && s.target[0].dead_letter_config[0].arn == var.dead_letter_queue_arn])
    error_message = "two retries, one hour, dead-letter queue"
  }
  assert {
    condition     = endswith(aws_iam_role.schedules.permissions_boundary, ":policy/iamp-useast2-baseline-boundary-org")
    error_message = "the role carries the boundary"
  }
  assert {
    condition = jsondecode(aws_iam_role.schedules.assume_role_policy).Statement[0].Principal.Service == "scheduler.amazonaws.com" && jsondecode(aws_iam_role.schedules.assume_role_policy).Statement[0].Condition.StringEquals == {
      "aws:SourceAccount" = "000000000000"
      "aws:SourceArn"     = "arn:aws:scheduler:us-east-2:000000000000:schedule-group/default"
    }
    error_message = "trust limited to the scheduler of this account"
  }
  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.schedules.policy).Statement : s.Action] == ["lambda:InvokeFunction", "sqs:SendMessage", ["kms:GenerateDataKey", "kms:Decrypt"]] && jsondecode(aws_iam_role_policy.schedules.policy).Statement[0].Resource == var.function_arn
    error_message = "the role only invokes the function and writes to the queue"
  }
  assert {
    condition     = [for s in output.function_statements : s.sid] == ["ReadNetworkState", "UseOwnSubnetAndEipForNatGateway", "CreateTaggedNatGateway", "TagNatGatewayOnCreate", "DeleteOwnNatGateway", "ManagePrivateDefaultRoute"]
    error_message = "statements of the function"
  }
  assert {
    condition     = jsonencode([output.function_statements[1].resources, output.function_statements[5].resources]) == jsonencode([["arn:aws:ec2:us-east-2:000000000000:subnet/subnet-0a", "arn:aws:ec2:us-east-2:000000000000:elastic-ip/eipalloc-0a"], ["arn:aws:ec2:us-east-2:000000000000:route-table/rtb-0a"]])
    error_message = "limited to the subnet, address and route table"
  }
  assert {
    condition     = jsonencode(output.function_statements[2].condition.StringEquals["aws:RequestTag/Name"]) == jsonencode(["nat-useast2-demo-app-dev"]) && length(output.function_statements[2].condition.StringEquals) == 6 && length(output.function_statements[4].condition.StringEquals) == 3
    error_message = "NAT gateways limited by their tags"
  }
}

run "disabled" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = alltrue([for s in aws_scheduler_schedule.this : s.state == "DISABLED"])
    error_message = "enabled flag"
  }
}

run "tags_are_required" {
  command = plan

  variables {
    nat_gateway_tags = { env-type = "dev" }
  }

  expect_failures = [var.nat_gateway_tags]
}
