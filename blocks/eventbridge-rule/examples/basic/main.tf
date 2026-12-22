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

module "eventbridge_rule" {
  source = "../../"

  context         = "demo"
  region_code     = "useast2"
  env_type        = "dev"
  name_descriptor = "order-created"
  description     = "Order events to the order handler"
  bus_name        = "evb-useast2-demo-dev"

  event_pattern = {
    source = ["com.example.orders"]
  }

  target = {
    id          = "order-handler"
    arn         = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-orders-dev"
    max_age     = 3600
    max_retries = 10
    dlq_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-orders-dlq-dev"
  }
}
