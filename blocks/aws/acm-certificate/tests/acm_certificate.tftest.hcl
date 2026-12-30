# Fixed settings, wait on and off.
mock_provider "aws" {
  mock_resource "aws_acm_certificate" {
    defaults = {
      arn = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000"
      domain_validation_options = [{
        domain_name           = "api.demo.example.com"
        resource_record_name  = "_a.api.demo.example.com."
        resource_record_type  = "CNAME"
        resource_record_value = "_b.acm-validations.aws."
      }]
    }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"
  domain_name = "api.demo.example.com"
}

run "waits_by_default" {
  command = apply

  assert {
    condition     = output.certificate_arn == "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000" && output.validation_record.type == "CNAME" && aws_acm_certificate.this.key_algorithm == "RSA_2048" && one(aws_acm_certificate.this.options).export == "DISABLED"
    error_message = "issued ARN, one record and fixed settings"
  }
  assert {
    condition     = aws_acm_certificate.this.tags.Name == "acm-useast2-demo-api-dev"
    error_message = "Name tag"
  }
}

run "no_wait_no_certificate_arn" {
  command = apply

  variables {
    wait_for_issuance = false
  }

  assert {
    condition     = output.certificate_arn == null && output.pending_certificate_arn == "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000" && length(aws_acm_certificate_validation.this) == 0
    error_message = "only the pending ARN without the wait"
  }
}

run "several_hosts" {
  command   = apply
  state_key = "several_hosts"

  variables {
    subject_alternative_names = ["www.demo.example.com"]
  }

  override_resource {
    target = aws_acm_certificate.this
    values = {
      domain_validation_options = [
        { domain_name = "api.demo.example.com", resource_record_name = "_a.api.demo.example.com.", resource_record_type = "CNAME", resource_record_value = "_b.acm-validations.aws." },
        { domain_name = "www.demo.example.com", resource_record_name = "_c.www.demo.example.com.", resource_record_type = "CNAME", resource_record_value = "_d.acm-validations.aws." },
      ]
    }
  }

  assert {
    condition     = output.validation_record.name == "_a.api.demo.example.com." && output.validation_records["www.demo.example.com"].name == "_c.www.demo.example.com." && length(output.validation_records) == 2
    error_message = "one record per host, the single output is the one of domain_name"
  }
}

run "rejects_repeated_name" {
  command = plan

  variables {
    subject_alternative_names = ["api.demo.example.com"]
  }

  expect_failures = [var.subject_alternative_names]
}

run "rejects_wildcard" {
  command = plan

  variables {
    domain_name = "*.demo.example.com"
  }

  expect_failures = [var.domain_name]
}

run "stops_without_a_validation_record" {
  command = apply
  # A state of its own, so the certificate of the earlier runs is not reused.
  state_key = "no_record"

  override_resource {
    target = aws_acm_certificate.this
    values = { domain_validation_options = [] }
  }

  expect_failures = [aws_acm_certificate.this]
}
