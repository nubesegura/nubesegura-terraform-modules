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

module "task" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"

  container_name = "add"
  image          = "000000000000.dkr.ecr.us-east-2.amazonaws.com/ecr-useast2-demo-ecs-add-dev:1.0.0"
  repository_arn = "arn:aws:ecr:us-east-2:000000000000:repository/ecr-useast2-demo-ecs-add-dev"
  cpu            = 256
  memory_mb      = 512
  container_port = 8443

  writable_volumes          = { tmp = "/tmp" }
  log_retention_days        = 14
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
}

output "task_definition_arn" {
  value = module.task.task_definition_arn
}
