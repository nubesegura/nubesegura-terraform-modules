output "user_pool_id" {
  description = "Id of the pool."
  value       = aws_cognito_user_pool.this.id
}

output "user_pool_arn" {
  description = "ARN of the pool."
  value       = aws_cognito_user_pool.this.arn
}

output "issuer_url" {
  description = "Issuer of the tokens of the pool."
  value       = "https://${aws_cognito_user_pool.this.endpoint}"
}

output "client_ids" {
  description = "Client ids by the key of clients."
  value       = { for key, client in aws_cognito_user_pool_client.this : key => client.id }
}

output "effective_settings" {
  description = "Settings the pool was configured with (read by the unit tests of the components)."
  value = {
    name                = local.pool_name
    deletion_protection = aws_cognito_user_pool.this.deletion_protection
    tier                = var.user_pool_tier
    mfa_configuration   = var.mfa_configuration
    username_attributes = var.username_attributes
    client_names        = local.client_names
  }
}
