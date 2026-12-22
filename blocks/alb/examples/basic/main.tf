terraform {
  required_version = "~> 1.16"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.37.0, < 7.0.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      team-owner   = "demo-team"
      project-name = "demo"
      app-name     = "demo"
      repo-name    = "demo-repository"
      env-type     = "dev"
    }
  }
}

module "load_balancer" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"

  vpc_id             = "vpc-00000000000000000"
  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  certificate_arn    = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  access_logs_bucket = "demo-shared-access-logs"
  access_logs_prefix = "demo-repository/dev"

  target_groups = {
    api = {
      descriptor   = "api"
      target_type  = "ip"
      port         = 8443
      health_check = { path = "/health" }
    }
  }

  rules = {
    api = {
      priority     = 110
      paths        = ["/api/v1/*"]
      target_group = "api"
      token = {
        issuer        = "https://issuer.example.com"
        jwks_endpoint = "https://issuer.example.com/.well-known/jwks.json"
        claims        = [{ name = "aud", values = ["demo-client"] }]
      }
    }
  }

  # Development only: public without a web ACL, and it can be destroyed.
  internet_facing                = true
  allow_internet_without_web_acl = true
  deletion_protection            = false
  http_redirect                  = true
}

output "dns_name" {
  value = module.load_balancer.dns_name
}
