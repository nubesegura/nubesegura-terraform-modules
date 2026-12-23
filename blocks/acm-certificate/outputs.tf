output "certificate_arn" {
  description = "ARN of the issued certificate; null when the block does not wait."
  value       = one(aws_acm_certificate_validation.this[*].certificate_arn)
}

output "pending_certificate_arn" {
  description = "ARN as soon as the certificate exists, possibly not issued: never for a listener, a domain or a distribution."
  value       = aws_acm_certificate.this.arn
}

output "validation_record" {
  description = "The DNS record that validates the certificate."
  value       = one([for o in aws_acm_certificate.this.domain_validation_options : { name = o.resource_record_name, type = o.resource_record_type, value = o.resource_record_value }])
}

output "domain_name" {
  description = "Host name of the certificate."
  value       = aws_acm_certificate.this.domain_name
}

output "effective_settings" {
  description = "Settings the certificate was configured with (read by the unit tests of the components)."
  value = {
    validation_method        = aws_acm_certificate.this.validation_method
    key_algorithm            = aws_acm_certificate.this.key_algorithm
    wait_for_issuance        = var.wait_for_issuance
    issuance_timeout_minutes = var.issuance_timeout_minutes
    name_tag                 = local.name_tag
  }
}
