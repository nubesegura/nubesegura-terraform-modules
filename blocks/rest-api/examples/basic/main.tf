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

module "rest_api" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"

  routes = {
    orders = {
      method        = "POST"
      path          = "orders"
      function_name = "fnc-useast2-demo-orders-dev"
      validate_body = true
      invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-orders-dev:live/invocations"
    }
  }

  base_paths           = ["/v1"]
  authorizer_name      = "users"
  cognito_user_pool_id = "us-east-2_EXAMPLE"
  validator_name       = "body"

  model = {
    name = "order"
    schema = jsonencode({
      type     = "object"
      required = ["id"]
      properties = {
        id = { type = "string" }
      }
    })
  }

  cors_allow_origin = "https://app.example.com"

  throttling = {
    rate_limit  = 50
    burst_limit = 100
  }

  tracing              = true
  log_retention_days   = 30
  domain_name          = "api.example.com"
  certificate_ssm_name = "/demo/dev/certificate-arn"
  alarm_topic_arn      = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
