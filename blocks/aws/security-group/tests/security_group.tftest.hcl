mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app-alb"
  description = "Load balancer"
  vpc_id      = "vpc-00000000000000000"
}

run "no_rules_by_default" {
  command = plan

  assert {
    condition     = aws_security_group.this.name == "sgp-useast2-demo-app-alb-dev" && length(aws_vpc_security_group_ingress_rule.this) == 0 && length(aws_vpc_security_group_egress_rule.this) == 0
    error_message = "name by formula; no ingress and no egress without rules"
  }
  assert {
    condition     = aws_security_group.this.tags.Name == "sgp-useast2-demo-app-alb-dev"
    error_message = "Name tag equals the group name"
  }
}

run "one_resource_per_rule" {
  command = apply

  variables {
    ingress_rules = {
      https = { description = "HTTPS", from_port = 443, to_port = 443, cidr_ipv4 = "0.0.0.0/0" }
    }
    egress_rules = {
      service = { description = "To the service", from_port = 8443, to_port = 8443, referenced_security_group_id = "sg-00000000000000000" }
      all     = { description = "All to a list", ip_protocol = "-1", prefix_list_id = "pl-00000000" }
    }
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.this["https"].cidr_ipv4 == "0.0.0.0/0" && aws_vpc_security_group_ingress_rule.this["https"].from_port == 443
    error_message = "the CIDR the caller wrote"
  }
  assert {
    condition     = keys(aws_vpc_security_group_egress_rule.this) == ["all", "service"] && aws_vpc_security_group_egress_rule.this["service"].referenced_security_group_id == "sg-00000000000000000"
    error_message = "one rule resource per key"
  }
}

run "two_peers_are_rejected" {
  command = plan

  variables {
    ingress_rules = {
      bad = { description = "Two peers", from_port = 443, to_port = 443, cidr_ipv4 = "10.0.0.0/8", prefix_list_id = "pl-00000000" }
    }
  }

  expect_failures = [var.ingress_rules]
}

run "no_peer_and_no_port_are_rejected" {
  command = plan

  variables {
    egress_rules = { bad = { description = "Nothing" } }
  }

  expect_failures = [var.egress_rules]
}
