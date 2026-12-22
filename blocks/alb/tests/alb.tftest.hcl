mock_provider "aws" {
  mock_resource "aws_lb" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:loadbalancer/app/demo/0000000000000000"
    }
  }
  mock_resource "aws_lb_listener" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:listener/app/demo/0000000000000000/1111111111111111"
    }
  }
  mock_resource "aws_lb_target_group" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/demo/2222222222222222"
    }
  }
}

variables {
  context            = "demo"
  region_code        = "useast2"
  env_type           = "dev"
  descriptor         = "api"
  vpc_id             = "vpc-00000000000000000"
  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  certificate_arn    = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  access_logs_bucket = "demo-shared-access-logs"
  access_logs_prefix = "demo-repository/dev"
}

run "safe_defaults_with_required_inputs_only" {
  command = apply

  assert {
    condition     = aws_lb.this.name == "alb-useast2-demo-api-dev" && aws_lb.this.internal && aws_lb.this.ip_address_type == "ipv4" && aws_lb.this.enable_deletion_protection && aws_lb.this.drop_invalid_header_fields && aws_lb.this.desync_mitigation_mode == "strictest" && aws_lb.this.idle_timeout == 60
    error_message = "internal, IPv4, protected, strict"
  }
  assert {
    condition     = aws_lb.this.access_logs[0].enabled && aws_lb.this.access_logs[0].bucket == "demo-shared-access-logs" && aws_lb.this.access_logs[0].prefix == "demo-repository/dev"
    error_message = "access logs on, to the given bucket"
  }
  assert {
    condition     = aws_lb_listener.https.port == 443 && aws_lb_listener.https.protocol == "HTTPS" && aws_lb_listener.https.ssl_policy == "ELBSecurityPolicy-TLS13-1-2-2021-06" && aws_lb_listener.https.default_action[0].type == "fixed-response" && aws_lb_listener.https.default_action[0].fixed_response[0].status_code == "404" && jsondecode(aws_lb_listener.https.default_action[0].fixed_response[0].message_body).error.code == "NOT_FOUND"
    error_message = "HTTPS with a JSON 404"
  }
  assert {
    condition     = length(aws_lb_listener.http) == 0 && length(aws_wafv2_web_acl_association.this) == 0
    error_message = "no port 80 and no web ACL"
  }
}

# Edge: ip targets, 443 and 80, token validation.
run "container_edge" {
  command = apply

  variables {
    context                        = "oecalc"
    descriptor                     = "ecs-api"
    internet_facing                = true
    allow_internet_without_web_acl = true
    deletion_protection            = false
    http_redirect                  = true
    target_groups = {
      add     = { descriptor = "ecs-add", target_type = "ip", port = 8443, health_check = { path = "/health" } }
      sub     = { descriptor = "ecs-sub", target_type = "ip", port = 8443, health_check = { path = "/health" } }
      mul     = { descriptor = "ecs-mul", target_type = "ip", port = 8443, health_check = { path = "/health" } }
      div     = { descriptor = "ecs-div", target_type = "ip", port = 8443, health_check = { path = "/health" } }
      history = { descriptor = "ecs-hist", target_type = "ip", port = 8443, health_check = { path = "/health" } }
    }
    rules = merge(
      { for k, p in { add = 10, sub = 20, mul = 30, div = 40, history = 50 } : "preflight-${k}" => {
        priority          = p
        paths             = ["/api/v1/${k}", "/api/ecs/v1/${k}"]
        methods           = ["OPTIONS"]
        target_group      = k
        without_token     = true
        token             = null
      } },
      { for k, p in { add = 110, sub = 120, mul = 130, div = 140, history = 150 } : "token-${k}" => {
        priority          = p
        paths             = ["/api/v1/${k}", "/api/ecs/v1/${k}"]
        methods           = []
        target_group      = k
        without_token     = false
        token = {
          issuer        = "https://issuer.example.com"
          jwks_endpoint = "https://issuer.example.com/.well-known/jwks.json"
          claims        = [{ name = "aud", values = ["demo-client"] }, { name = "token_use", values = ["id"] }]
        }
      } },
    )
  }

  override_resource {
    target = aws_lb_target_group.this["history"]
    values = {
      arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/history/3333333333333333"
    }
  }

  assert {
    condition     = aws_lb.this.name == "alb-useast2-oecalc-ecs-api-dev" && !aws_lb.this.internal && !aws_lb.this.enable_deletion_protection
    error_message = "public dev load balancer without web ACL, by explicit inputs"
  }
  assert {
    condition     = aws_lb_listener.http[0].port == 80 && aws_lb_listener.http[0].default_action[0].type == "redirect" && aws_lb_listener.http[0].default_action[0].redirect[0].status_code == "HTTP_301" && aws_lb_listener.http[0].default_action[0].redirect[0].port == "443"
    error_message = "port 80 only redirects"
  }
  assert {
    condition     = length(aws_lb_target_group.this) == 5 && aws_lb_target_group.this["history"].name == "tg-useast2-oecalc-ecs-hist-dev" && alltrue([for g in aws_lb_target_group.this : g.target_type == "ip" && g.protocol == "HTTPS" && g.port == 8443 && g.deregistration_delay == "30" && g.health_check[0].protocol == "HTTPS" && g.health_check[0].interval == 15 && g.health_check[0].unhealthy_threshold == 3])
    error_message = "five HTTPS ip groups"
  }
  assert {
    condition     = length(aws_lb_listener_rule.this) == 10 && length(aws_lb_listener_rule.this["preflight-add"].action) == 1 && length(aws_lb_listener_rule.this["preflight-add"].condition) == 2 && [for a in aws_lb_listener_rule.this["token-history"].action : a.type] == ["jwt-validation", "forward"] && length(aws_lb_listener_rule.this["token-history"].action[0].jwt_validation[0].additional_claim) == 2 && aws_lb_listener_rule.this["token-history"].action[1].target_group_arn == output.target_group_arns["history"]
    error_message = "ten rules, token check before the forward"
  }
  assert {
    condition     = length(output.target_group_arns) == 5 && length(output.target_group_arn_suffixes) == 5
    error_message = "target group outputs by key"
  }
}

# Instance targets, default forward, only 443.
run "instance_template" {
  command = apply

  variables {
    context                = "oecalc"
    descriptor             = "instance"
    env_type               = "prod"
    internet_facing        = true
    web_acl_arn            = "arn:aws:wafv2:us-east-2:000000000000:regional/webacl/demo/00000000-0000-0000-0000-000000000000"
    desync_mitigation_mode = "defensive"
    default_target_group   = "api"
    target_groups = {
      api = {
        descriptor   = "instance"
        target_type  = "instance"
        port         = 8443
        health_check = { path = "/api/instance/v1/health", interval = 10, unhealthy_threshold = 2 }
      }
    }
  }

  assert {
    condition     = aws_lb.this.name == "alb-useast2-oecalc-instance-prod" && aws_lb.this.desync_mitigation_mode == "defensive" && aws_lb.this.enable_deletion_protection && length(aws_wafv2_web_acl_association.this) == 1
    error_message = "defensive, protected, web ACL associated"
  }
  assert {
    condition     = aws_lb_listener.https.default_action[0].type == "forward" && aws_lb_listener.https.default_action[0].target_group_arn == output.target_group_arns["api"] && length(aws_lb_listener.https.default_action[0].fixed_response) == 0 && length(aws_lb_listener.http) == 0 && length(aws_lb_listener_rule.this) == 0
    error_message = "default forward, only 443"
  }
  assert {
    condition     = aws_lb_target_group.this["api"].target_type == "instance" && aws_lb_target_group.this["api"].health_check[0].interval == 10
    error_message = "instance targets with their health check"
  }
}

run "internet_without_web_acl_fails" {
  command = plan

  variables {
    internet_facing = true
  }

  expect_failures = [aws_lb.this]
}

run "rule_without_token_decision_fails" {
  command = plan

  variables {
    target_groups = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules         = { open = { priority = 10, paths = ["/a"], target_group = "api" } }
  }

  expect_failures = [var.rules]
}

run "rule_with_both_token_options_fails" {
  command = plan

  variables {
    target_groups = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules = { both = {
      priority      = 10
      paths         = ["/a"]
      target_group  = "api"
      without_token = true
      token         = { issuer = "https://issuer.example.com", jwks_endpoint = "https://issuer.example.com/jwks.json", claims = [{ name = "aud", values = ["demo-client"] }] }
    } }
  }

  expect_failures = [var.rules]
}

run "token_rule_without_claims_fails" {
  command = plan

  variables {
    target_groups = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules = { a = {
      priority     = 10
      paths        = ["/a"]
      target_group = "api"
      token        = { issuer = "https://issuer.example.com", jwks_endpoint = "https://issuer.example.com/jwks.json" }
    } }
  }

  expect_failures = [var.rules]
}

run "token_rule_on_default_target_group_fails" {
  command = plan

  variables {
    default_target_group = "api"
    target_groups        = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules = { a = {
      priority     = 10
      paths        = ["/a"]
      target_group = "api"
      token        = { issuer = "https://issuer.example.com", jwks_endpoint = "https://issuer.example.com/jwks.json", claims = [{ name = "aud", values = ["demo-client"] }] }
    } }
  }

  expect_failures = [aws_lb_listener.https]
}

run "six_condition_values_fail" {
  command = plan

  variables {
    target_groups = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules         = { a = { priority = 10, paths = ["/a", "/b", "/c", "/d", "/e"], methods = ["GET"], target_group = "api", without_token = true } }
  }

  expect_failures = [var.rules]
}

run "repeated_priority_fails" {
  command = plan

  variables {
    target_groups = { api = { descriptor = "api", target_type = "ip", port = 8443, health_check = { path = "/health" } } }
    rules = {
      a = { priority = 10, paths = ["/a"], target_group = "api", without_token = true }
      b = { priority = 10, paths = ["/b"], target_group = "api", without_token = true }
    }
  }

  expect_failures = [var.rules]
}

run "load_balancer_name_of_33_characters_fails" {
  command = plan

  variables {
    descriptor = "abcdefghijkl"
  }

  expect_failures = [aws_lb.this]
}

# Separate runs: the load balancer depends on the groups, so its check is not reached when a group fails.
run "target_group_name_of_33_characters_fails" {
  command = plan

  variables {
    target_groups = {
      api = { descriptor = "abcdefghijklm", target_type = "ip", port = 8443, health_check = { path = "/health" } }
    }
  }

  expect_failures = [aws_lb_target_group.this]
}
