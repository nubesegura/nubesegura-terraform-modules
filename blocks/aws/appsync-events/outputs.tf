output "api_id" {
  description = "Events API id."
  value       = aws_appsync_api.this.api_id
}

output "api_arn" {
  description = "Events API ARN, for publish and subscribe policies."
  value       = aws_appsync_api.this.api_arn
}

output "http_domain" {
  description = "HTTP host of the Events API."
  value       = local.dns["http"]

  precondition {
    condition     = contains(keys(local.dns), "http")
    error_message = "The Events API returned no HTTP domain."
  }
}

output "realtime_domain" {
  description = "Real-time host of the Events API."
  value       = local.dns["realtime"]

  precondition {
    condition     = contains(keys(local.dns), "realtime")
    error_message = "The Events API returned no real-time domain."
  }
}

output "namespace_arns" {
  description = "Namespace ARNs by name."
  value       = { for name, namespace in aws_appsync_channel_namespace.this : name => namespace.channel_namespace_arn }
}

output "log_group_name" {
  description = "Log group of the API."
  value       = aws_cloudwatch_log_group.this.name
}

output "effective_settings" {
  description = "Settings the block was configured with (read by the unit tests of the components)."
  value = {
    client_id_regex    = local.client_id_regex
    log_level          = "ERROR"
    log_retention_days = var.log_retention_days
    namespaces         = { for name, n in var.namespaces : name => { publish = n.publish_auth_modes, subscribe = n.subscribe_auth_modes } }
  }
}
