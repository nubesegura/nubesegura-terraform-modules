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

module "sns_topic" {
  source = "../../"

  context                 = "demo"
  region_code             = "useast2"
  env_type                = "dev"
  descriptor              = "alarms"
  kms_key_id              = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  allow_cloudwatch_alarms = true
}
