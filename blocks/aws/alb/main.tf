locals {
  suffix = "${var.region_code}-${var.context}"
  name   = "alb-${local.suffix}-${var.descriptor}-${var.env_type}"
}

resource "aws_lb" "this" {
  name               = local.name
  load_balancer_type = "application"
  internal           = !var.internet_facing
  ip_address_type    = "ipv4"
  subnets            = var.subnet_ids
  security_groups    = var.security_group_ids

  enable_deletion_protection = var.deletion_protection
  drop_invalid_header_fields = true
  desync_mitigation_mode     = var.desync_mitigation_mode
  idle_timeout               = var.idle_timeout

  access_logs {
    enabled = true
    bucket  = var.access_logs_bucket
    prefix  = var.access_logs_prefix
  }

  # So that a destroy removes the load balancer first: if deletion protection refuses it, the groups and their ARNs stay.
  depends_on = [aws_lb_target_group.this]

  lifecycle {
    precondition {
      condition     = length(local.name) <= 32
      error_message = "the load balancer name ${local.name} is longer than 32 characters: shorten context or descriptor."
    }
    precondition {
      condition     = !var.internet_facing || var.web_acl_arn != null || var.allow_internet_without_web_acl
      error_message = "an internet-facing load balancer needs web_acl_arn, or allow_internet_without_web_acl = true."
    }
  }
}

# A change of port, target type or VPC replaces a group, and the name stays taken until the old one is gone.
resource "aws_lb_target_group" "this" {
  for_each = var.target_groups

  name                 = "tg-${local.suffix}-${each.value.descriptor}-${var.env_type}"
  target_type          = each.value.target_type
  vpc_id               = var.vpc_id
  port                 = each.value.port
  protocol             = "HTTPS"
  protocol_version     = "HTTP1"
  deregistration_delay = each.value.deregistration_delay

  health_check {
    enabled             = true
    protocol            = "HTTPS"
    port                = "traffic-port"
    path                = each.value.health_check.path
    interval            = each.value.health_check.interval
    timeout             = each.value.health_check.timeout
    healthy_threshold   = each.value.health_check.healthy_threshold
    unhealthy_threshold = each.value.health_check.unhealthy_threshold
    matcher             = each.value.health_check.matcher
  }

  lifecycle {
    precondition {
      condition     = length("tg-${local.suffix}-${each.value.descriptor}-${var.env_type}") <= 32
      error_message = "the target group name tg-${local.suffix}-${each.value.descriptor}-${var.env_type} is longer than 32 characters: shorten context or its descriptor."
    }
  }
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = var.default_target_group == null ? "fixed-response" : "forward"
    target_group_arn = var.default_target_group == null ? null : aws_lb_target_group.this[var.default_target_group].arn

    dynamic "fixed_response" {
      for_each = var.default_target_group == null ? [404] : []

      content {
        content_type = "application/json"
        message_body = jsonencode({ error = { code = "NOT_FOUND", message = "Not found" } })
        status_code  = tostring(fixed_response.value)
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.default_target_group == null ? true : alltrue([for r in var.rules : r.token == null || r.target_group != var.default_target_group])
      error_message = "the default target group gets unmatched requests without a token check: it cannot be the target of a token rule."
    }
  }
}

resource "aws_lb_listener" "http" {
  count = var.http_redirect ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      protocol    = "HTTPS"
      port        = "443"
      status_code = "HTTP_301"
    }
  }
}

resource "aws_lb_listener_rule" "this" {
  for_each = var.rules

  listener_arn = aws_lb_listener.https.arn
  priority     = each.value.priority

  dynamic "action" {
    for_each = each.value.token == null ? [] : [each.value.token]

    content {
      type  = "jwt-validation"
      order = 1

      jwt_validation {
        issuer        = action.value.issuer
        jwks_endpoint = action.value.jwks_endpoint

        dynamic "additional_claim" {
          for_each = action.value.claims

          content {
            name   = additional_claim.value.name
            values = additional_claim.value.values
            format = additional_claim.value.format
          }
        }
      }
    }
  }

  action {
    type             = "forward"
    order            = each.value.token == null ? 1 : 2
    target_group_arn = aws_lb_target_group.this[each.value.target_group].arn
  }

  condition {
    path_pattern {
      values = each.value.paths
    }
  }

  dynamic "condition" {
    for_each = length(each.value.methods) > 0 ? [each.value.methods] : []

    content {
      http_request_method {
        values = condition.value
      }
    }
  }
}

resource "aws_wafv2_web_acl_association" "this" {
  count = var.web_acl_arn == null ? 0 : 1

  resource_arn = aws_lb.this.arn
  web_acl_arn  = var.web_acl_arn

  depends_on = [aws_lb_listener.https]
}
