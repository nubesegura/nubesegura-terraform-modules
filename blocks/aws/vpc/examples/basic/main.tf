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

module "vpc" {
  source = "../../"

  context        = "demo"
  region_code    = "useast2"
  env_type       = "dev"
  cidr_block     = "10.0.0.0/16"
  create_nat_eip = true
}
