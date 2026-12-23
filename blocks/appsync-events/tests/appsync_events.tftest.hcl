# Authorization modes, roles and the dns keys.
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
  descriptor                = "live"
  cognito                   = { user_pool_id = "us-east-2_Example00", allowed_client_ids = ["exampleclientid0000000000a"] }
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  namespaces                = { updates = { code_handlers = null } }
}

run "secure_defaults" {
  command = apply

  override_resource {
    target = aws_appsync_api.this
    values = { api_id = "abc123", dns = { Http = "h.example.com", REALTIME = "r.example.com" } }
  }
  override_resource {
    target = aws_iam_role.logs
    values = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-live-logs-dev" }
  }
  override_resource {
    target = aws_cloudwatch_log_group.this
    values = { arn = "arn:aws:logs:us-east-2:000000000000:log-group:/aws/appsync/apis/abc123" }
  }

  assert {
    condition     = output.http_domain == "h.example.com" && output.realtime_domain == "r.example.com"
    error_message = "dns keys read without regard to case"
  }
  assert {
    condition     = one(one(aws_appsync_api.this.event_config).default_publish_auth_mode).auth_type == "AWS_IAM" && one(one(aws_appsync_api.this.event_config).default_subscribe_auth_mode).auth_type == "AMAZON_COGNITO_USER_POOLS" && one(one(aws_appsync_api.this.event_config).log_config).log_level == "ERROR"
    error_message = "default modes and error logs"
  }
  assert {
    condition     = toset([for p in one(aws_appsync_api.this.event_config).auth_provider : p.auth_type]) == toset(["AMAZON_COGNITO_USER_POOLS", "AWS_IAM"]) && toset([for m in one(aws_appsync_api.this.event_config).connection_auth_mode : m.auth_type]) == toset(["AMAZON_COGNITO_USER_POOLS", "AWS_IAM"]) && length(one(aws_appsync_api.this.event_config).auth_provider) == 2 && length(one(aws_appsync_api.this.event_config).connection_auth_mode) == 2
    error_message = "only Cognito and IAM, providers and connections"
  }
  assert {
    condition     = aws_iam_role.logs.permissions_boundary == "arn:aws:iam::000000000000:policy/iamp-useast2-baseline-boundary-org"
    error_message = "logs role boundary"
  }
  assert {
    condition     = one(one(aws_appsync_api.this.event_config).auth_provider[0].cognito_config).app_id_client_regex == "^(exampleclientid0000000000a)$" && aws_iam_role.logs.name == "iamr-useast2-demo-live-logs-dev" && jsondecode(aws_iam_role.logs.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == "000000000000"
    error_message = "anchored clients and role trust"
  }
  assert {
    condition     = one(aws_appsync_channel_namespace.this["updates"].publish_auth_mode).auth_type == "AWS_IAM" && aws_cloudwatch_log_group.this.kms_key_id == var.kms_key_arn && jsondecode(aws_iam_role_policy.logs.policy).Statement[0].Resource == "arn:aws:logs:us-east-2:000000000000:log-group:/aws/appsync/apis/abc123:*"
    error_message = "namespace modes and own log group only"
  }
}

run "fails_without_the_realtime_domain" {
  command = apply
  # A state of its own, so the values of the earlier run are not reused.
  state_key = "missing_domain"

  override_resource {
    target = aws_appsync_api.this
    values = { api_id = "abc123", dns = { HTTP = "h.example.com" } }
  }
  override_resource {
    target = aws_iam_role.logs
    values = { arn = "arn:aws:iam::000000000000:role/iamr-useast2-demo-live-logs-dev" }
  }
  override_resource {
    target = aws_cloudwatch_log_group.this
    values = { arn = "arn:aws:logs:us-east-2:000000000000:log-group:/aws/appsync/apis/abc123" }
  }

  expect_failures = [output.realtime_domain]
}

run "rejects_open_client_expression" {
  command = plan

  variables {
    cognito = { user_pool_id = "us-east-2_Example00", allowed_client_ids = [".*"] }
  }

  expect_failures = [var.cognito]
}
