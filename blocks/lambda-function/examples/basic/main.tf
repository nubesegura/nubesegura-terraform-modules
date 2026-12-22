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

module "lambda_function" {
  source = "../../"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  service                   = "orders"
  runtime                   = "python3.14"
  architecture              = "arm64"
  memory_mb                 = 256
  timeout_s                 = 10
  tracing                   = true
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  artifact = {
    bucket     = "example-artifacts"
    key        = "functions/orders.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }

  alarm_topic_arn = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
