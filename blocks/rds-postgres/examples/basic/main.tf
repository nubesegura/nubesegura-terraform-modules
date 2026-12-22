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

module "database" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"

  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  engine_major_version = "17"
  instance_class       = "db.t4g.micro"
  multi_az             = false
  db_name              = "app"
  master_username      = "appadmin"
  master_rotation_days = 7
  log_retention_days   = 14

  # Development only: the database can be destroyed and leaves nothing behind.
  deletion_protection      = false
  skip_final_snapshot      = true
  delete_automated_backups = true
  apply_immediately        = true
  backup_retention_days    = 1
}

output "address" {
  value = module.database.address
}
