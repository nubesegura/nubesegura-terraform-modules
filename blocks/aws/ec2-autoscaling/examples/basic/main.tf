terraform {
  required_version = "~> 1.16"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.37.0, < 7.0.0"
    }
  }
}

locals {
  tags = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}

provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = local.tags
  }
}

module "servers" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"

  image_id      = "ami-00000000000000000"
  instance_type = "t4g.micro"
  # With a real profile, the depends_on on the role policy goes on the profile resource, never on this module.
  instance_profile_arn = "arn:aws:iam::000000000000:instance-profile/demo"
  security_group_ids   = ["sg-00000000000000000"]
  subnet_ids           = ["subnet-00000000000000000", "subnet-11111111111111111"]
  min_size             = 1
  max_size             = 2
  propagated_tags      = local.tags

  target_tracking = {
    cpu = { target_value = 60, predefined_metric_type = "ASGAverageCPUUtilization" }
  }
}
