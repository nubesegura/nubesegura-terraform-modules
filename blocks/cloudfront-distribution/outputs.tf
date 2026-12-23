output "distribution_id" {
  description = "Id of the distribution."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "ARN of the distribution, for the policies of its origins."
  value       = aws_cloudfront_distribution.this.arn
}

output "distribution_domain_name" {
  description = "Domain name of the distribution, the target of DNS aliases."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "effective_settings" {
  description = "Settings the distribution was configured with (read by the unit tests of the components)."
  value = {
    aliases           = var.aliases
    price_class       = var.price_class
    minimum_tls       = one(aws_cloudfront_distribution.this.viewer_certificate).minimum_protocol_version
    web_acl_arn       = var.web_acl_arn
    origins           = { for key, o in var.origins : key => o.type }
    routes            = var.routes
    spa_fallback      = var.spa_fallback
    access_logs       = var.access_log_destination_arn != null
    blocked_countries = var.blocked_countries
  }
}
