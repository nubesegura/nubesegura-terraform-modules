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

module "cloudfront_distribution" {
  source = "../../"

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
