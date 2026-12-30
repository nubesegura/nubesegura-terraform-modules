# Optional inputs of the key: names, conditions and the EventBridge statement.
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
  context              = "demo"
  region_code          = "useast2"
  env_type             = "dev"
  deletion_window_days = 7
  via_services         = ["sqs", "sns", "s3"]
  service_producers    = ["cloudwatch.amazonaws.com", "events.amazonaws.com"]
  description          = "Data key of demo"
}

run "names_tag_and_conditions" {
  command = plan

  variables {
    alias_descriptor           = "app-data"
    policy_id                  = "demo-key-policy"
    name_tag                   = true
    restrict_to_caller_account = true
    grant_via_services         = ["s3"]
  }

  assert {
    condition     = aws_kms_alias.this.name == "alias/kms-useast2-demo-app-data-dev" && aws_kms_key.this.tags == tomap({ Name = "kms-useast2-demo-app-data-dev" })
    error_message = "descriptor in the alias and in the Name tag"
  }
  assert {
    condition     = jsondecode(aws_kms_key.this.policy).Id == "demo-key-policy"
    error_message = "policy id of the input"
  }
  assert {
    condition     = alltrue([for i in [1, 2] : jsondecode(aws_kms_key.this.policy).Statement[i].Condition.StringEquals["kms:CallerAccount"] == "000000000000"])
    error_message = "caller account on usage and grants"
  }
  assert {
    condition     = tolist(jsondecode(aws_kms_key.this.policy).Statement[2].Condition.StringEquals["kms:ViaService"]) == tolist(["s3.us-east-2.amazonaws.com"]) && length(jsondecode(aws_kms_key.this.policy).Statement[1].Condition.StringEquals["kms:ViaService"]) == 3
    error_message = "grants have their own service list; usage keeps via_services"
  }
}

run "events_without_source_account" {
  command = plan

  variables {
    allow_events_without_source_account = true
  }

  assert {
    condition     = tolist(jsondecode(aws_kms_key.this.policy).Statement[3].Principal.Service) == tolist(["cloudwatch.amazonaws.com"]) && jsondecode(aws_kms_key.this.policy).Statement[3].Condition.StringEquals["aws:SourceAccount"] == "000000000000"
    error_message = "the other producers keep the source account"
  }
  assert {
    condition     = jsondecode(aws_kms_key.this.policy).Statement[4] == { Sid = "EventBridgeToEncryptedTopics", Effect = "Allow", Principal = { Service = "events.amazonaws.com" }, Action = ["kms:Decrypt", "kms:GenerateDataKey*"], Resource = "*" }
    error_message = "events in its own statement without a condition"
  }
}

run "events_as_only_producer" {
  command = plan

  variables {
    service_producers                   = ["events.amazonaws.com"]
    allow_events_without_source_account = true
  }

  assert {
    condition     = !contains([for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid], "AwsServiceProducers")
    error_message = "no statement without principals"
  }
}

run "events_option_needs_the_producer" {
  command = plan

  variables {
    service_producers                   = ["cloudwatch.amazonaws.com"]
    allow_events_without_source_account = true
  }

  expect_failures = [var.allow_events_without_source_account]
}
