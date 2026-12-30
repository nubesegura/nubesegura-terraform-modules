# Secure defaults, behaviors by origin type, and the optional parts on and off.
mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "web"

  aliases                 = ["www.demo.example.com"]
  certificate_arn         = "arn:aws:acm:us-east-1:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  content_security_policy = "default-src 'self'"
  default_origin          = "site"
  allow_missing_web_acl   = true

  origins = {
    site = { type = "s3", domain_name = "demo-site.s3.us-east-2.amazonaws.com", access_control_descriptor = "web" }
    api  = { type = "function_url", domain_name = "abc123.lambda-url.us-east-2.on.aws", access_control_descriptor = "api" }
  }
  routes = [{ path_pattern = "/api/*", origin = "api" }]
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = one(aws_cloudfront_distribution.this.viewer_certificate).minimum_protocol_version == "TLSv1.2_2021" && aws_cloudfront_distribution.this.default_cache_behavior[0].viewer_protocol_policy == "redirect-to-https" && aws_cloudfront_distribution.this.ordered_cache_behavior[0].viewer_protocol_policy == "https-only"
    error_message = "TLS policy and HTTPS"
  }
  assert {
    condition     = length(aws_cloudfront_origin_access_control.this) == 2 && aws_cloudfront_origin_access_control.this["api"].origin_access_control_origin_type == "lambda" && alltrue([for c in aws_cloudfront_origin_access_control.this : c.signing_behavior == "always"]) && one([for o in aws_cloudfront_distribution.this.origin : o if o.origin_id == "api"]).custom_origin_config[0].origin_protocol_policy == "https-only"
    error_message = "origin access control on every origin, HTTPS to the function"
  }
  assert {
    condition     = one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).frame_options).frame_option == "DENY" && one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).strict_transport_security).access_control_max_age_sec == 63072000 && aws_cloudfront_distribution.this.tags.Name == "cfd-useast2-demo-web-dev"
    error_message = "security headers and Name tag"
  }
  assert {
    condition     = one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).strict_transport_security).include_subdomains && one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).strict_transport_security).preload && length(one(aws_cloudfront_response_headers_policy.this.security_headers_config).content_type_options) == 1
    error_message = "HSTS with subdomains and preload, nosniff"
  }
  assert {
    condition     = one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).referrer_policy).referrer_policy == "strict-origin-when-cross-origin" && one(one(aws_cloudfront_response_headers_policy.this.security_headers_config).content_security_policy).content_security_policy == "default-src 'self'"
    error_message = "referrer and content security policies"
  }
  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].cache_policy_id == "658327ea-f89d-4fab-a63d-7e88639e58f6" && aws_cloudfront_distribution.this.ordered_cache_behavior[0].cache_policy_id == "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
    error_message = "the bucket is cached (CachingOptimized), the function is not (CachingDisabled)"
  }
  assert {
    condition     = length(aws_cloudwatch_log_delivery.this) == 0 && one(one(aws_cloudfront_distribution.this.restrictions).geo_restriction).restriction_type == "none" && length(aws_cloudfront_distribution.this.custom_error_response) == 0
    error_message = "no logs, restriction or fallback by default"
  }
}

run "logs_countries_and_fallback" {
  command = plan

  variables {
    access_log_destination_arn = "arn:aws:s3:::demo-logs/cdn"
    blocked_countries          = ["AQ"]
    spa_fallback               = true
  }

  assert {
    condition     = aws_cloudwatch_log_delivery_source.this[0].region == "us-east-1" && length(aws_cloudwatch_log_delivery.this) == 1 && one(one(aws_cloudfront_distribution.this.restrictions).geo_restriction).restriction_type == "blacklist" && length(aws_cloudfront_distribution.this.custom_error_response) == 2
    error_message = "optional parts"
  }
  assert {
    condition     = aws_cloudwatch_log_delivery_destination.this[0].region == "us-east-1" && aws_cloudwatch_log_delivery.this[0].region == "us-east-1"
    error_message = "destination and delivery in us-east-1"
  }
}

run "no_aliases_and_custom_headers" {
  command = plan

  variables {
    aliases                 = []
    allow_missing_aliases   = true
    custom_response_headers = [{ header = "Permissions-Policy", value = "camera=()" }]
  }

  assert {
    condition     = length(coalesce(aws_cloudfront_distribution.this.aliases, [])) == 0 && one(one(aws_cloudfront_response_headers_policy.this.custom_headers_config).items).override == false
    error_message = "no aliases, and the header does not override the origin by default"
  }
}

run "rejects_no_aliases_without_opt_in" {
  command = plan

  variables {
    aliases = []
  }

  expect_failures = [var.aliases]
}

run "rejects_security_header_as_custom" {
  command = plan

  variables {
    custom_response_headers = [{ header = "x-frame-options", value = "SAMEORIGIN" }]
  }

  expect_failures = [var.custom_response_headers]
}

run "rejects_more_than_ten_custom_headers" {
  command = plan

  variables {
    custom_response_headers = [for i in range(11) : { header = "X-Demo-${i}", value = "demo" }]
  }

  expect_failures = [var.custom_response_headers]
}

run "rejects_missing_web_acl" {
  command = plan

  variables {
    allow_missing_web_acl = false
  }

  expect_failures = [var.web_acl_arn]
}

run "rejects_certificate_of_another_region" {
  command = plan

  variables {
    certificate_arn = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.certificate_arn]
}

run "rejects_long_access_control_name" {
  command = plan

  variables {
    origins = {
      site = { type = "s3", domain_name = "demo-site.s3.us-east-2.amazonaws.com", access_control_descriptor = "web" }
      api  = { type = "function_url", domain_name = "abc123.lambda-url.us-east-2.on.aws", access_control_descriptor = "aaaaaaaaaaaaaaaaaaaaaa-bbbbbbbbbbbbbbbbbbbbb" }
    }
  }

  expect_failures = [aws_cloudfront_origin_access_control.this]
}

# Ids are unknown at plan, so the attachments need an apply of the mock provider.
# Keep this run last: later runs would read its state, with mock values that are not ARNs.
run "attachments" {
  command = apply

  assert {
    condition     = alltrue([for o in aws_cloudfront_distribution.this.origin : o.origin_access_control_id == aws_cloudfront_origin_access_control.this[o.origin_id].id])
    error_message = "each origin uses its own origin access control"
  }
  assert {
    condition     = alltrue([for b in concat(aws_cloudfront_distribution.this.default_cache_behavior, aws_cloudfront_distribution.this.ordered_cache_behavior) : b.response_headers_policy_id == aws_cloudfront_response_headers_policy.this.id])
    error_message = "every behavior sends the security headers"
  }
}
