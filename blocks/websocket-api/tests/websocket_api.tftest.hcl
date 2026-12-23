# Secure defaults, deployment trigger and permissions.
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
  context            = "demo"
  region_code        = "useast2"
  env_type           = "dev"
  descriptor         = "live"
  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days = 30
  throttling         = { rate_limit = 10, burst_limit = 20 }
  authorizer         = { function_name = "fnc-useast2-demo-auth-dev", invoke_arn = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-auth-dev/invocations" }
  integrations       = { handler = { function_name = "fnc-useast2-demo-handler-dev", invoke_arn = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-handler-dev/invocations" } }
  routes = {
    "$connect" = { integration = "handler" }
    "$default" = { integration = "handler", two_way = true }
  }
}

run "secure_defaults" {
  command = apply

  override_resource {
    target = aws_apigatewayv2_api.this
    values = { id = "abc123", execution_arn = "arn:aws:execute-api:us-east-2:000000000000:abc123" }
  }
  override_resource {
    target = aws_apigatewayv2_authorizer.this
    values = { id = "auth01" }
  }
  override_resource {
    target = aws_cloudwatch_log_group.access
    values = { arn = "arn:aws:logs:us-east-2:000000000000:log-group:/aws/apigateway/demo" }
  }

  assert {
    condition     = aws_apigatewayv2_route.this["$connect"].authorization_type == "CUSTOM" && aws_apigatewayv2_route.this["$default"].authorization_type == "NONE" && aws_apigatewayv2_authorizer.this.identity_sources == toset(["route.request.header.Authorization"])
    error_message = "$connect is authorized"
  }
  assert {
    condition     = aws_apigatewayv2_stage.this.name == "dev" && !aws_apigatewayv2_stage.this.auto_deploy && !one(aws_apigatewayv2_stage.this.default_route_settings).data_trace_enabled && one(aws_apigatewayv2_stage.this.default_route_settings).logging_level == "ERROR"
    error_message = "explicit deployment, errors only, no message bodies"
  }
  assert {
    condition     = aws_lambda_permission.authorizer.source_arn == "arn:aws:execute-api:us-east-2:000000000000:abc123/authorizers/auth01" && aws_lambda_permission.integration["handler"].source_arn == "arn:aws:execute-api:us-east-2:000000000000:abc123/*"
    error_message = "invoke permissions"
  }
  assert {
    condition     = aws_cloudwatch_log_group.execution.name == "/aws/apigateway/abc123/dev" && aws_cloudwatch_log_group.execution.kms_key_id == var.kms_key_arn && aws_cloudwatch_log_group.access.kms_key_id == var.kms_key_arn && !strcontains(var.access_log_format, "sourceIp")
    error_message = "encrypted log groups without client address"
  }
  assert {
    condition     = length(aws_apigatewayv2_route_response.this) == 1 && output.domain_url == null && output.domain_target_name == null
    error_message = "one two-way route and no domain"
  }
  assert {
    condition     = !aws_apigatewayv2_api.this.disable_execute_api_endpoint
    error_message = "generated endpoint open by default"
  }
}

run "token_changes_the_deployment_trigger" {
  command = plan

  variables {
    redeploy_token = "2"
  }

  assert {
    condition     = output.effective_settings.deployment_trigger != run.secure_defaults.effective_settings.deployment_trigger
    error_message = "a new token alone forces a deployment"
  }
}

run "another_authorizer_changes_the_trigger" {
  command = plan

  variables {
    authorizer = { function_name = "fnc-useast2-demo-other-dev", invoke_arn = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-other-dev/invocations" }
  }

  assert {
    condition     = output.effective_settings.deployment_trigger != run.secure_defaults.effective_settings.deployment_trigger
    error_message = "a changed authorizer forces a deployment"
  }
}

run "domain_only" {
  command = plan

  variables {
    custom_domain                = { domain_name = "ws.demo.example.com", certificate_arn = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000" }
    disable_execute_api_endpoint = true
  }

  assert {
    condition     = aws_apigatewayv2_api.this.disable_execute_api_endpoint && one(aws_apigatewayv2_domain_name.this[0].domain_name_configuration).security_policy == "TLS_1_2" && length(aws_apigatewayv2_api_mapping.this) == 1
    error_message = "endpoint closed, domain with TLS 1.2"
  }
}

run "rejects_closed_endpoint_without_domain" {
  command = plan

  variables {
    disable_execute_api_endpoint = true
  }

  expect_failures = [var.disable_execute_api_endpoint]
}

run "rejects_routes_without_connect" {
  command = plan

  variables {
    routes = { "$default" = { integration = "handler" } }
  }

  expect_failures = [var.routes]
}
