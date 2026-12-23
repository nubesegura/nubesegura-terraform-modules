# Principal patterns, log groups, grant denial and account statements of the key policy.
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
  via_services         = ["sqs", "dynamodb"]
  service_producers    = ["cloudwatch.amazonaws.com"]
  description          = "Data key of demo"
}

run "extra_statements" {
  command = plan

  variables {
    grant_via_services           = ["dynamodb"]
    usage_principal_arn_patterns = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-*-dev"]
    grant_principal_arn_patterns = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-pipeline-dev"]
    log_group_arn_patterns       = ["arn:aws:logs:us-east-2:000000000000:log-group:/aws/lambda/fnc-useast2-demo-*-dev"]
    deny_direct_grants           = true
    account_statements = [{
      sid       = "LogRead"
      actions   = ["kms:Decrypt"]
      condition = { StringEquals = { "kms:ViaService" = ["logs.us-east-2.amazonaws.com"] } }
    }]
  }

  assert {
    condition     = [for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid] == ["KeyAdministration", "KeyUsageByAccountPrincipals", "KeyGrantsForAwsResources", "AwsServiceProducers", "CloudWatchLogsService", "LogRead", "DenyDirectGrants", "DenyGrantsOutsideViaServices"]
    error_message = "statements and their order"
  }
  assert {
    condition     = alltrue([for i in [1, 2] : length(jsondecode(aws_kms_key.this.policy).Statement[i].Condition.ArnLike["aws:PrincipalArn"]) == 1])
    error_message = "usage and grants limited to the principal patterns"
  }
  assert {
    condition     = jsondecode(aws_kms_key.this.policy).Statement[7].Effect == "Deny" && tolist(jsondecode(aws_kms_key.this.policy).Statement[7].Condition.StringNotEqualsIfExists["kms:ViaService"]) == tolist(["dynamodb.us-east-2.amazonaws.com"])
    error_message = "grants outside the grant services are denied"
  }
  assert {
    condition     = jsondecode(aws_kms_key.this.policy).Statement[6].Effect == "Deny" && jsondecode(aws_kms_key.this.policy).Statement[6].Action == "kms:CreateGrant" && jsondecode(aws_kms_key.this.policy).Statement[6].Condition == { BoolIfExists = { "kms:GrantIsForAWSResource" = "false" } }
    error_message = "direct grants are denied"
  }
}

run "denies_grants_by_other_principals" {
  command = plan

  variables {
    grant_principal_arn_patterns    = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-pipeline-dev"]
    deny_grants_by_other_principals = true
  }

  assert {
    condition     = one([for s in jsondecode(aws_kms_key.this.policy).Statement : s if s.Sid == "DenyGrantsByOtherPrincipals"]).Effect == "Deny" && one([for s in jsondecode(aws_kms_key.this.policy).Statement : s if s.Sid == "DenyGrantsByOtherPrincipals"]).Action == "kms:CreateGrant" && tolist(one([for s in jsondecode(aws_kms_key.this.policy).Statement : s if s.Sid == "DenyGrantsByOtherPrincipals"]).Condition.ArnNotLike["aws:PrincipalArn"]) == tolist(var.grant_principal_arn_patterns)
    error_message = "only CreateGrant is denied, to principals outside the patterns"
  }
}

run "no_principal_deny_by_default" {
  command = plan

  variables {
    grant_principal_arn_patterns = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-pipeline-dev"]
  }

  assert {
    condition     = !contains([for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid], "DenyGrantsByOtherPrincipals")
    error_message = "the denial is opt-in"
  }
}

run "rejects_principal_deny_without_patterns" {
  command = plan

  variables {
    deny_grants_by_other_principals = true
  }

  expect_failures = [var.deny_grants_by_other_principals]
}

run "rejects_usage_patterns_with_direct_grants" {
  command = plan

  variables {
    usage_principal_arn_patterns = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-worker-dev"]
  }

  expect_failures = [var.usage_principal_arn_patterns]
}

run "rejects_reserved_sid" {
  command = plan

  variables {
    account_statements = [{
      sid       = "KeyAdministration"
      actions   = ["kms:Decrypt"]
      condition = { StringEquals = { "kms:ViaService" = ["logs.us-east-2.amazonaws.com"] } }
    }]
  }

  expect_failures = [var.account_statements]
}

run "rejects_wildcard_action" {
  command = plan

  variables {
    account_statements = [{
      sid       = "Escape"
      actions   = ["kms:Create*"]
      condition = { StringEquals = { "kms:ViaService" = ["logs.us-east-2.amazonaws.com"] } }
    }]
  }

  expect_failures = [var.account_statements]
}

run "rejects_empty_condition" {
  command = plan

  variables {
    account_statements = [{ sid = "Open", actions = ["kms:Decrypt"], condition = {} }]
  }

  expect_failures = [var.account_statements]
}
