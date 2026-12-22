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

module "dynamodb_table" {
  source = "../../"

  context                = "demo"
  region_code            = "useast2"
  env_type               = "dev"
  descriptor             = "orders"
  hash_key               = "id"
  attributes             = [{ name = "id", type = "S" }]
  kms_key_arn            = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  point_in_time_recovery = true
  deletion_protection    = true
  contributor_insights   = false
  alarm_topic_arn        = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
