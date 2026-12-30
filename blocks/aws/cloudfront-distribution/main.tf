locals {
  name_segments = "${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  logs_name     = "cfd-${local.name_segments}-logs"

  # Managed policies of CloudFront, by their documented ids.
  cache_optimized_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
  cache_disabled_id         = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
  all_viewer_except_host_id = "b689b0a8-53d0-40ab-baf2-68738e2966ac"

  behaviors = {
    s3 = {
      viewer_protocol_policy   = "redirect-to-https"
      allowed_methods          = ["GET", "HEAD", "OPTIONS"]
      compress                 = true
      cache_policy_id          = local.cache_optimized_id
      origin_request_policy_id = null
    }
    function_url = {
      viewer_protocol_policy   = "https-only"
      allowed_methods          = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
      compress                 = false
      cache_policy_id          = local.cache_disabled_id
      origin_request_policy_id = local.all_viewer_except_host_id
    }
  }
  default_behavior = local.behaviors[var.origins[var.default_origin].type]
  access_control_names = {
    for key, origin in var.origins : key => "oac-${var.region_code}-${var.context}-${origin.access_control_descriptor}-${var.env_type}"
  }
}

resource "aws_cloudfront_origin_access_control" "this" {
  for_each = var.origins

  name                              = local.access_control_names[each.key]
  description                       = each.value.access_control_description
  origin_access_control_origin_type = each.value.type == "s3" ? "s3" : "lambda"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"

  lifecycle {
    precondition {
      condition     = length(local.access_control_names[each.key]) <= 64
      error_message = "the origin access control name exceeds 64 characters; shorten access_control_descriptor or context."
    }
  }
}

resource "aws_cloudfront_response_headers_policy" "this" {
  name    = "rhp-${local.name_segments}"
  comment = var.headers_comment

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 63072000
      include_subdomains         = true
      preload                    = true
      override                   = true
    }

    content_type_options {
      override = true
    }

    frame_options {
      frame_option = "DENY"
      override     = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }

    content_security_policy {
      content_security_policy = var.content_security_policy
      override                = true
    }
  }

  dynamic "custom_headers_config" {
    for_each = length(var.custom_response_headers) > 0 ? [true] : []

    content {
      dynamic "items" {
        for_each = var.custom_response_headers

        content {
          header   = items.value.header
          value    = items.value.value
          override = items.value.override
        }
      }
    }
  }
}

resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  is_ipv6_enabled     = true
  http_version        = "http2and3"
  comment             = var.comment
  aliases             = var.aliases
  price_class         = var.price_class
  default_root_object = var.default_root_object
  web_acl_id          = var.web_acl_arn
  tags                = { Name = "cfd-${local.name_segments}" }

  dynamic "origin" {
    for_each = var.origins

    content {
      origin_id                = origin.key
      domain_name              = origin.value.domain_name
      origin_access_control_id = aws_cloudfront_origin_access_control.this[origin.key].id

      dynamic "custom_origin_config" {
        for_each = origin.value.type == "function_url" ? [true] : []

        content {
          http_port              = 80
          https_port             = 443
          origin_protocol_policy = "https-only"
          origin_ssl_protocols   = ["TLSv1.2"]
        }
      }
    }
  }

  default_cache_behavior {
    target_origin_id           = var.default_origin
    viewer_protocol_policy     = local.default_behavior.viewer_protocol_policy
    allowed_methods            = local.default_behavior.allowed_methods
    cached_methods             = ["GET", "HEAD"]
    compress                   = local.default_behavior.compress
    cache_policy_id            = local.default_behavior.cache_policy_id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id
  }

  dynamic "ordered_cache_behavior" {
    for_each = var.routes

    content {
      path_pattern               = ordered_cache_behavior.value.path_pattern
      target_origin_id           = ordered_cache_behavior.value.origin
      viewer_protocol_policy     = local.behaviors[var.origins[ordered_cache_behavior.value.origin].type].viewer_protocol_policy
      allowed_methods            = local.behaviors[var.origins[ordered_cache_behavior.value.origin].type].allowed_methods
      cached_methods             = ["GET", "HEAD"]
      compress                   = local.behaviors[var.origins[ordered_cache_behavior.value.origin].type].compress
      cache_policy_id            = local.behaviors[var.origins[ordered_cache_behavior.value.origin].type].cache_policy_id
      origin_request_policy_id   = local.behaviors[var.origins[ordered_cache_behavior.value.origin].type].origin_request_policy_id
      response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id
    }
  }

  # A private bucket answers 403 for a missing object; a single page application handles the path itself.
  dynamic "custom_error_response" {
    for_each = var.spa_fallback ? [403, 404] : []

    content {
      error_code            = custom_error_response.value
      response_code         = 200
      response_page_path    = "/index.html"
      error_caching_min_ttl = 60
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = length(var.blocked_countries) == 0 ? "none" : "blacklist"
      locations        = var.blocked_countries
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}

# Standard logging (v2). CloudFront takes these three resources only in us-east-1.
resource "aws_cloudwatch_log_delivery_source" "this" {
  count = var.access_log_destination_arn == null ? 0 : 1

  region       = "us-east-1"
  name         = local.logs_name
  log_type     = "ACCESS_LOGS"
  resource_arn = aws_cloudfront_distribution.this.arn

  lifecycle {
    precondition {
      condition     = length(local.logs_name) <= 60
      error_message = "the log delivery name exceeds 60 characters; shorten descriptor or context."
    }
  }
}

resource "aws_cloudwatch_log_delivery_destination" "this" {
  count = var.access_log_destination_arn == null ? 0 : 1

  region = "us-east-1"
  name   = local.logs_name

  delivery_destination_configuration {
    destination_resource_arn = var.access_log_destination_arn
  }
}

resource "aws_cloudwatch_log_delivery" "this" {
  count = var.access_log_destination_arn == null ? 0 : 1

  region                   = "us-east-1"
  delivery_source_name     = aws_cloudwatch_log_delivery_source.this[0].name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.this[0].arn
}
