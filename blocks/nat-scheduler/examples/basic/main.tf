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

module "nat_scheduler" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"

  function_arn = module.function.function_arn
  off_schedule = "cron(0 22 * * ? *)"
  on_schedule  = "cron(0 8 * * ? *)"
  time_zone    = "Etc/UTC"

  dead_letter_queue_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-nat-dlq-dev"
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  public_subnet_id       = "subnet-00000000000000000"
  eip_allocation_id      = "eipalloc-00000000000000000"
  private_route_table_id = "rtb-00000000000000000"

  nat_gateway_tags = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}

module "function" {
  source = "../../../lambda-function"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  service     = "nat-scheduler"

  runtime                   = "python3.14"
  architecture              = "arm64"
  memory_mb                 = 128
  timeout_s                 = 300
  tracing                   = false
  log_retention_days        = 7
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  alarm_topic_arn           = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"

  statements = module.nat_scheduler.function_statements

  dead_letter = {
    queue_arn   = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-nat-dlq-dev"
    kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  }

  artifact = {
    bucket     = "demo-artifacts"
    key        = "nat-scheduler.zip"
    sha256_b64 = "47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU="
  }
}
