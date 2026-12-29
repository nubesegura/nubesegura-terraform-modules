locals {
  name_tag          = "acm-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  validation_method = "DNS"
  key_algorithm     = "RSA_2048"
  host_names        = concat([var.domain_name], var.subject_alternative_names)
  validation_records = [for o in aws_acm_certificate.this.domain_validation_options : {
    host = o.domain_name, name = o.resource_record_name, type = o.resource_record_type, value = o.resource_record_value
  }]
}

# DNS validation, not exportable. The Region is the one of the provider the caller passes.
resource "aws_acm_certificate" "this" {
  domain_name       = var.domain_name
  validation_method = local.validation_method
  key_algorithm     = local.key_algorithm

  # ACM always lists domain_name here, so this is its own value for one host. Passing the whole list (never null)
  # also makes the removal of the last additional name replace the certificate.
  subject_alternative_names = local.host_names

  options {
    export = "DISABLED"
  }

  tags = { Name = local.name_tag }

  lifecycle {
    create_before_destroy = true

    postcondition {
      condition     = length(self.domain_validation_options) == length(local.host_names)
      error_message = "ACM must return exactly one validation record per host name."
    }
  }
}

# Only watches the certificate until it is issued; publishing the record is the caller's job.
resource "aws_acm_certificate_validation" "this" {
  count = var.wait_for_issuance ? 1 : 0

  certificate_arn = aws_acm_certificate.this.arn

  timeouts {
    create = "${var.issuance_timeout_minutes}m"
  }
}
