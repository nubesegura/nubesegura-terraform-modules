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

# Two groups that name each other: the service sends to the database and the database accepts only the service.
module "service" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "service"
  description = "Service: egress to the database"
  vpc_id      = "vpc-00000000000000000"

  egress_rules = {
    database = {
      description                  = "Service to the database"
      from_port                    = 5432
      to_port                      = 5432
      referenced_security_group_id = module.database.security_group_id
    }
  }
}

module "database" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "database"
  description = "Database: ingress from the service only"
  vpc_id      = "vpc-00000000000000000"

  ingress_rules = {
    service = {
      description                  = "Database port from the service"
      from_port                    = 5432
      to_port                      = 5432
      referenced_security_group_id = module.service.security_group_id
    }
  }
}
