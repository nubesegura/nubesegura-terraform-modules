# Optional descriptor and archive description.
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
  archive_retention_days = 14
}

run "no_new_inputs_keeps_the_names" {
  command = plan

  assert {
    condition     = aws_cloudwatch_event_bus.this.name == "evb-useast2-demo-dev" && aws_cloudwatch_event_archive.this.name == "evba-useast2-demo-dev" && aws_cloudwatch_event_archive.this.description == null
    error_message = "null descriptor and description give the previous names and no description"
  }
}

run "descriptor_and_description" {
  command = plan

  variables {
    descriptor          = "instance"
    archive_description = "Events of the instance workload."
  }

  assert {
    condition     = aws_cloudwatch_event_bus.this.name == "evb-useast2-demo-instance-dev" && aws_cloudwatch_event_archive.this.name == "evba-useast2-demo-instance-dev"
    error_message = "the descriptor is part of both names"
  }
  assert {
    condition     = jsondecode(aws_cloudwatch_event_bus_policy.this.policy).Statement[0].Resource == "arn:aws:events:us-east-2:000000000000:event-bus/evb-useast2-demo-instance-dev" && aws_cloudwatch_event_archive.this.event_source_arn == output.bus_arn
    error_message = "the policy and the archive point to the new bus"
  }
  assert {
    condition     = aws_cloudwatch_event_archive.this.description == "Events of the instance workload."
    error_message = "archive description from the input"
  }
}

run "invalid_descriptor_is_rejected" {
  command = plan

  variables {
    descriptor = "Not_Kebab"
  }

  expect_failures = [var.descriptor]
}

run "long_archive_name_is_rejected" {
  command = plan

  variables {
    descriptor = "a-descriptor-that-is-much-too-long-here"
  }

  expect_failures = [var.descriptor]
}

run "empty_description_is_rejected" {
  command = plan

  variables {
    archive_description = ""
  }

  expect_failures = [var.archive_description]
}
