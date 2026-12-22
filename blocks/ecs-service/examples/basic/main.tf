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

module "service" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"

  cluster_arn         = "arn:aws:ecs:us-east-2:000000000000:cluster/ecsc-useast2-demo-app-dev"
  task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ecs-add-dev:1"
  desired_count       = 1
  subnet_ids          = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids  = ["sg-00000000000000000"]

  load_balancer = {
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/tg-useast2-demo-ecs-add-dev/0000000000000000"
    container_name   = "add"
    container_port   = 8443
  }
}

output "service_name" {
  value = module.service.service_name
}
