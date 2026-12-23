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

module "websocket_api" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "live"

  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days = 30
  throttling         = { rate_limit = 10, burst_limit = 20 }

  authorizer = {
    function_name = "fnc-useast2-demo-auth-dev"
    invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-auth-dev/invocations"
  }
  integrations = {
    handler = {
      function_name = "fnc-useast2-demo-handler-dev"
      invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-handler-dev/invocations"
    }
  }
  routes = {
    "$connect"    = { integration = "handler" }
    "$disconnect" = { integration = "handler" }
    "$default"    = { integration = "handler", two_way = true }
  }
}
