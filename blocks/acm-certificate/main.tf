locals {
  name_tag          = "acm-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  validation_method = "DNS"
  key_algorithm     = "RSA_2048"
}

# One host, DNS validation, not exportable. The Region is the one of the provider the caller passes.
resource "aws_acm_certificate" "this" {
  domain_name       = var.domain_name
  validation_method = local.validation_method
  key_algorithm     = local.key_algorithm

  options {
    export = "DISABLED"
  }

  tags = { Name = local.name_tag }

  lifecycle {
    create_before_destroy = true

    postcondition {
      condition     = length(self.domain_validation_options) == 1
      error_message = "ACM must return exactly one validation record."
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
