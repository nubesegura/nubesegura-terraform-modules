# custom_statements: it replaces the general statements and can express a role-scoped policy. The expected policy of
# tests/fixtures/scoped_policy.json is the key policy of a CloudFormation template with its intrinsics resolved.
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
  via_services         = []
  service_producers    = []
  description          = "Main CMK of demo ai backend (dev)"
  alias_descriptor     = "ai"
  policy_id            = "kms-useast2-demo-ai-dev"
  name_tag             = true

  custom_statements = [
    {
      sid     = "DeployRoleCreatorUse"
      actions = ["kms:Decrypt", "kms:GenerateDataKey"]
      condition = {
        StringEquals = {
          "kms:CallerAccount" = ["000000000000"]
          "kms:ViaService"    = ["bedrock.us-east-2.amazonaws.com", "bedrock-agentcore.us-east-2.amazonaws.com"]
        }
        ArnEquals = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-baseline-githubdeploy-org"] }
      }
    },
    {
      sid     = "DeployRoleTableCreate"
      actions = ["kms:Decrypt"]
      condition = {
        StringEquals = { "kms:CallerAccount" = ["000000000000"], "kms:ViaService" = ["dynamodb.us-east-2.amazonaws.com"] }
        ArnEquals    = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-baseline-githubdeploy-org"] }
      }
    },
    {
      sid                = "AlarmsPublishToTopic"
      actions            = ["kms:GenerateDataKey*", "kms:Decrypt"]
      service_principals = ["cloudwatch.amazonaws.com"]
      condition = {
        StringEquals = { "aws:SourceAccount" = ["000000000000"] }
        ArnLike      = { "aws:SourceArn" = ["arn:aws:cloudwatch:us-east-2:000000000000:alarm:alrm-useast2-demo-ai-*-dev"] }
      }
    },
    {
      sid                = "LogsEncryptLogGroups"
      actions            = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
      service_principals = ["logs.us-east-2.amazonaws.com"]
      condition          = { ArnLike = { "kms:EncryptionContext:aws:logs:arn" = ["arn:aws:logs:us-east-2:000000000000:log-group:*"] } }
    },
    {
      sid     = "DeadLetterProducers"
      actions = ["kms:GenerateDataKey", "kms:Decrypt"]
      condition = {
        StringEquals = { "kms:CallerAccount" = ["000000000000"], "kms:ViaService" = ["sqs.us-east-2.amazonaws.com"] }
        ArnEquals = { "aws:PrincipalArn" = [
          "arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-nat-schedules-dev",
          "arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-nat-fnc-dev",
        ] }
      }
    },
    {
      sid     = "GuardrailUsers"
      actions = ["kms:Decrypt"]
      condition = {
        StringEquals = { "kms:CallerAccount" = ["000000000000"], "kms:ViaService" = ["bedrock.us-east-2.amazonaws.com"] }
        ArnEquals = { "aws:PrincipalArn" = [
          "arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-api-dev",
          "arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-harness-dev",
        ] }
      }
    },
    {
      sid     = "GatewayDataKey"
      actions = ["kms:Decrypt", "kms:GenerateDataKey"]
      condition = {
        StringEquals         = { "kms:CallerAccount" = ["000000000000"] }
        StringEqualsIfExists = { "kms:ViaService" = ["bedrock-agentcore.us-east-2.amazonaws.com"] }
        ArnEquals            = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-gateway-dev"] }
        StringLike           = { "kms:EncryptionContext:gatewayId" = ["agcg-useast2-demo-ai-*-dev-*"] }
      }
    },
    {
      sid     = "GatewayDataKeyByArn"
      actions = ["kms:Decrypt", "kms:GenerateDataKey"]
      condition = {
        StringEquals         = { "kms:CallerAccount" = ["000000000000"] }
        StringEqualsIfExists = { "kms:ViaService" = ["bedrock-agentcore.us-east-2.amazonaws.com"] }
        ArnEquals            = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-gateway-dev"] }
        StringLike           = { "kms:EncryptionContext:aws:bedrock-agentcore-gateway:arn" = ["arn:aws:bedrock-agentcore:us-east-2:000000000000:gateway/agcg-useast2-demo-ai-*-dev-*"] }
      }
    },
    {
      sid     = "GatewayKeyDescribeAndGrant"
      actions = ["kms:DescribeKey"]
      condition = {
        StringEquals         = { "kms:CallerAccount" = ["000000000000"] }
        StringEqualsIfExists = { "kms:ViaService" = ["bedrock-agentcore.us-east-2.amazonaws.com"] }
        ArnEquals            = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-gateway-dev"] }
      }
    },
    {
      sid     = "GatewayKeyGrant"
      actions = ["kms:CreateGrant"]
      condition = {
        StringEquals                = { "kms:CallerAccount" = ["000000000000"], "kms:GrantConstraintType" = ["EncryptionContextSubset"] }
        StringEqualsIfExists        = { "kms:ViaService" = ["bedrock-agentcore.us-east-2.amazonaws.com"] }
        ArnEquals                   = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-gateway-dev"] }
        "ForAllValues:StringEquals" = { "kms:GrantOperations" = ["Decrypt", "GenerateDataKey"] }
        StringLike                  = { "kms:EncryptionContext:aws:bedrock-agentcore-gateway:arn" = ["arn:aws:bedrock-agentcore:us-east-2:000000000000:gateway/agcg-useast2-demo-ai-*-dev-*"] }
      }
    },
    {
      sid     = "QuotaTableUsers"
      actions = ["kms:Decrypt", "kms:GenerateDataKey"]
      condition = {
        StringEquals = { "kms:CallerAccount" = ["000000000000"], "kms:ViaService" = ["dynamodb.us-east-2.amazonaws.com"] }
        ArnEquals    = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-ai-api-dev"] }
      }
    },
  ]
}

run "scoped_policy_statement_by_statement" {
  command = plan

  assert {
    condition     = [for s in jsondecode(aws_kms_key.this.policy).Statement : s.Sid] == [for s in jsondecode(file("tests/fixtures/scoped_policy.json")).Statement : s.Sid]
    error_message = "same statements in the same order, without the general ones"
  }
  assert {
    condition     = alltrue([for i, s in jsondecode(file("tests/fixtures/scoped_policy.json")).Statement : jsonencode(try(jsondecode(aws_kms_key.this.policy).Statement[i], null)) == jsonencode(s)])
    error_message = "statements that differ: ${join(", ", [for i, s in jsondecode(file("tests/fixtures/scoped_policy.json")).Statement : s.Sid if jsonencode(try(jsondecode(aws_kms_key.this.policy).Statement[i], null)) != jsonencode(s)])}"
  }
  assert {
    condition     = jsonencode(jsondecode(aws_kms_key.this.policy)) == jsonencode(jsondecode(file("tests/fixtures/scoped_policy.json")))
    error_message = "the whole policy, Id and Version included"
  }
}

run "administration_and_wildcard_actions_are_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "Wide", actions = ["kms:*"], condition = { StringEquals = { "kms:CallerAccount" = ["000000000000"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "wildcard_principal_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "Any", actions = ["kms:Decrypt"], service_principals = ["*"], condition = { StringEquals = { "aws:SourceAccount" = ["000000000000"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "only_optional_conditions_are_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "Open", actions = ["kms:Decrypt"], condition = { StringEqualsIfExists = { "kms:ViaService" = ["sqs.us-east-2.amazonaws.com"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "unlimited_grant_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "Grant", actions = ["kms:CreateGrant"], condition = { StringEquals = { "kms:CallerAccount" = ["000000000000"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "ignored_restriction_is_refused" {
  command = plan

  variables {
    restrict_to_caller_account = true
  }

  expect_failures = [var.custom_statements]
}

run "negated_string_operator_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], condition = { StringNotEquals = { "kms:ViaService" = ["sqs.us-east-2.amazonaws.com"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "negated_arn_operator_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], condition = { ArnNotEquals = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/x"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "boolean_only_condition_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], service_principals = ["sns.amazonaws.com"], condition = { Bool = { "aws:SecureTransport" = ["true"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "wildcard_only_value_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], condition = { StringLike = { "kms:CallerAccount" = ["**"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "principal_without_account_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], condition = { ArnLike = { "aws:PrincipalArn" = ["arn:aws:iam::*:role/x"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "repeated_sid_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:Decrypt"], condition = { StringEquals = { "kms:CallerAccount" = ["000000000000"] } } }, { sid = "S", actions = ["kms:Decrypt"], condition = { StringEquals = { "kms:CallerAccount" = ["000000000000"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "empty_list_is_refused" {
  command = plan

  variables {
    custom_statements = []
  }

  expect_failures = [var.custom_statements]
}

run "grant_of_create_grant_is_refused" {
  command = plan

  variables {
    custom_statements = [{ sid = "S", actions = ["kms:CreateGrant"], condition = { StringEquals = { "kms:GrantOperations" = ["Decrypt", "CreateGrant"] } } }]
  }

  expect_failures = [var.custom_statements]
}

run "unused_via_services_is_refused" {
  command = plan

  variables {
    custom_statements  = [{ sid = "S", actions = ["kms:Decrypt"], condition = { StringEquals = { "kms:CallerAccount" = ["000000000000"] } } }]
    via_services       = ["sqs"]
    grant_via_services = ["sqs"]
    deny_direct_grants = true
  }

  expect_failures = [var.custom_statements]
}
