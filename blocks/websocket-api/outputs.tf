output "api_id" {
  description = "API id."
  value       = aws_apigatewayv2_api.this.id
}

output "api_name" {
  description = "API name."
  value       = aws_apigatewayv2_api.this.name
}

output "execution_arn" {
  description = "ARN prefix of invoke permissions and connection management policies."
  value       = aws_apigatewayv2_api.this.execution_arn
}

output "stage_name" {
  description = "Stage name."
  value       = aws_apigatewayv2_stage.this.name
}

output "stage_url" {
  description = "WebSocket URL of the stage."
  value       = aws_apigatewayv2_stage.this.invoke_url
}

output "domain_url" {
  description = "WebSocket URL of the custom domain; null without it."
  value       = var.custom_domain == null ? null : "wss://${var.custom_domain.domain_name}"
}

output "domain_target_name" {
  description = "Target of the DNS alias of the custom domain; null without it."
  value       = one(aws_apigatewayv2_domain_name.this[*].domain_name_configuration[0].target_domain_name)
}

output "domain_hosted_zone_id" {
  description = "Hosted zone of that target; null without it."
  value       = one(aws_apigatewayv2_domain_name.this[*].domain_name_configuration[0].hosted_zone_id)
}

output "access_log_group_name" {
  description = "Access log group."
  value       = aws_cloudwatch_log_group.access.name
}

output "execution_log_group_name" {
  description = "Execution log group."
  value       = aws_cloudwatch_log_group.execution.name
}

output "effective_settings" {
  description = "Settings the block was configured with (read by the unit tests of the components)."
  value = {
    route_keys         = sort(keys(var.routes))
    identity_sources   = var.authorizer.identity_sources
    auto_deploy        = aws_apigatewayv2_stage.this.auto_deploy
    deployment_trigger = aws_apigatewayv2_deployment.this.triggers.redeployment
    throttling         = var.throttling
    route_throttling   = var.route_throttling
    access_log_format  = var.access_log_format
    log_retention_days = var.log_retention_days
  }
}
