output "api_id" {
  description = "GraphQL API id."
  value       = aws_appsync_graphql_api.this.id
}

output "api_arn" {
  description = "GraphQL API ARN."
  value       = aws_appsync_graphql_api.this.arn
}

output "graphql_url" {
  description = "GraphQL endpoint."
  value       = aws_appsync_graphql_api.this.uris["GRAPHQL"]

  precondition {
    condition     = contains(keys(aws_appsync_graphql_api.this.uris), "GRAPHQL")
    error_message = "The GraphQL API returned no GraphQL address."
  }
}

output "realtime_url" {
  description = "Real-time endpoint of subscriptions."
  value       = aws_appsync_graphql_api.this.uris["REALTIME"]

  precondition {
    condition     = contains(keys(aws_appsync_graphql_api.this.uris), "REALTIME")
    error_message = "The GraphQL API returned no real-time address."
  }
}

output "log_group_name" {
  description = "Log group of the API."
  value       = aws_cloudwatch_log_group.this.name
}

output "effective_settings" {
  description = "Settings the block was configured with (read by the unit tests of the components)."
  value = {
    client_id_regex    = local.client_id_regex
    introspection      = var.introspection
    log_level          = "ERROR"
    log_retention_days = var.log_retention_days
    data_sources       = sort(concat(keys(var.lambda_data_sources), keys(var.dynamodb_data_sources)))
    resolvers          = sort(keys(var.resolvers))
  }
}
