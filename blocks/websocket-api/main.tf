data "aws_partition" "current" {}

locals {
  api_name              = "apig-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  authorizer_name       = "apiga-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  access_log_group_name = "/aws/apigateway/${local.api_name}"

  # Fixed values of the integrations and routes; they are part of the deployment trigger.
  integration_type     = "AWS_PROXY"
  integration_method   = "POST"
  passthrough_behavior = "WHEN_NO_MATCH"
  response_key         = "$default"
  authorizer_type      = "REQUEST"

  two_way_routes = { for key, route in var.routes : key => route if route.two_way }

  # Configured values only: hashing whole resources would force a second deployment on the next run.
  deployment_values = {
    route_selection_expression = var.route_selection_expression
    authorizer = {
      type             = local.authorizer_type
      uri              = var.authorizer.invoke_arn
      identity_sources = sort(var.authorizer.identity_sources)
    }
    integrations = { for key, integration in var.integrations : key => {
      type        = local.integration_type
      method      = local.integration_method
      passthrough = local.passthrough_behavior
      uri         = integration.invoke_arn
    } }
    routes = { for key, route in var.routes : key => {
      integration   = route.integration
      two_way       = route.two_way
      authorization = key == "$connect" ? "CUSTOM" : "NONE"
      response_key  = local.response_key
    } }
    execute_api_endpoint_disabled = var.disable_execute_api_endpoint
    redeploy_token                = var.redeploy_token
  }
}

resource "aws_apigatewayv2_api" "this" {
  name                       = local.api_name
  description                = var.description
  protocol_type              = "WEBSOCKET"
  route_selection_expression = var.route_selection_expression

  disable_execute_api_endpoint = var.disable_execute_api_endpoint
}

resource "aws_apigatewayv2_authorizer" "this" {
  api_id           = aws_apigatewayv2_api.this.id
  name             = local.authorizer_name
  authorizer_type  = local.authorizer_type
  authorizer_uri   = var.authorizer.invoke_arn
  identity_sources = var.authorizer.identity_sources
}

resource "aws_apigatewayv2_integration" "this" {
  for_each = var.integrations

  api_id               = aws_apigatewayv2_api.this.id
  integration_type     = local.integration_type
  integration_uri      = each.value.invoke_arn
  integration_method   = local.integration_method
  passthrough_behavior = local.passthrough_behavior
}

resource "aws_apigatewayv2_route" "this" {
  for_each = var.routes

  api_id                              = aws_apigatewayv2_api.this.id
  route_key                           = each.key
  authorization_type                  = each.key == "$connect" ? "CUSTOM" : "NONE"
  authorizer_id                       = each.key == "$connect" ? aws_apigatewayv2_authorizer.this.id : null
  route_response_selection_expression = each.value.two_way ? local.response_key : null
  target                              = "integrations/${aws_apigatewayv2_integration.this[each.value.integration].id}"
}

resource "aws_apigatewayv2_route_response" "this" {
  for_each = local.two_way_routes

  api_id             = aws_apigatewayv2_api.this.id
  route_id           = aws_apigatewayv2_route.this[each.key].id
  route_response_key = local.response_key
}

# A WebSocket stage serves a snapshot: every change of the values above needs a new deployment. Removing a route needs a
# second one, asked for with redeploy_token, because the first snapshot may still hold it (see the README).
resource "aws_apigatewayv2_deployment" "this" {
  api_id = aws_apigatewayv2_api.this.id

  triggers = {
    redeployment = sha1(jsonencode(local.deployment_values))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_apigatewayv2_authorizer.this,
    aws_apigatewayv2_integration.this,
    aws_apigatewayv2_route.this,
    aws_apigatewayv2_route_response.this,
  ]
}

# Both groups are created here, so the service never creates one without key and retention.
resource "aws_cloudwatch_log_group" "access" {
  name              = local.access_log_group_name
  kms_key_id        = var.kms_key_arn
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_log_group" "execution" {
  name              = "/aws/apigateway/${aws_apigatewayv2_api.this.id}/${var.env_type}"
  kms_key_id        = var.kms_key_arn
  retention_in_days = var.log_retention_days
}

resource "aws_apigatewayv2_stage" "this" {
  api_id        = aws_apigatewayv2_api.this.id
  name          = var.env_type
  auto_deploy   = false
  deployment_id = aws_apigatewayv2_deployment.this.id

  default_route_settings {
    throttling_rate_limit  = var.throttling.rate_limit
    throttling_burst_limit = var.throttling.burst_limit
    logging_level          = "ERROR"
    data_trace_enabled     = false
  }

  dynamic "route_settings" {
    for_each = var.route_throttling

    content {
      route_key              = route_settings.key
      throttling_rate_limit  = route_settings.value.rate_limit
      throttling_burst_limit = route_settings.value.burst_limit
      logging_level          = "ERROR"
      data_trace_enabled     = false
    }
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.access.arn
    format          = var.access_log_format
  }

  depends_on = [aws_apigatewayv2_route.this, aws_cloudwatch_log_group.execution]
}

resource "aws_lambda_permission" "authorizer" {
  action        = "lambda:InvokeFunction"
  function_name = var.authorizer.function_name
  principal     = "apigateway.${data.aws_partition.current.dns_suffix}"
  source_arn    = "${aws_apigatewayv2_api.this.execution_arn}/authorizers/${aws_apigatewayv2_authorizer.this.id}"
}

resource "aws_lambda_permission" "integration" {
  for_each = var.integrations

  action        = "lambda:InvokeFunction"
  function_name = each.value.function_name
  principal     = "apigateway.${data.aws_partition.current.dns_suffix}"
  source_arn    = "${aws_apigatewayv2_api.this.execution_arn}/*"
}

resource "aws_apigatewayv2_domain_name" "this" {
  count = var.custom_domain == null ? 0 : 1

  domain_name = var.custom_domain.domain_name

  domain_name_configuration {
    certificate_arn = var.custom_domain.certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }
}

resource "aws_apigatewayv2_api_mapping" "this" {
  count = var.custom_domain == null ? 0 : 1

  api_id      = aws_apigatewayv2_api.this.id
  domain_name = aws_apigatewayv2_domain_name.this[0].id
  stage       = aws_apigatewayv2_stage.this.id
}
