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

module "appsync_graphql" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "live"

  cognito                   = { user_pool_id = "us-east-2_Example00", allowed_client_ids = ["exampleclientid0000000000a"] }
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  schema                    = "type Query { ping: String }"
  query_depth_limit         = 5
  resolver_count_limit      = 10
  tracing                   = true

  lambda_data_sources    = { ds_ping = { function_arn = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev" } }
  data_source_statements = [{ sid = "InvokePing", actions = ["lambda:InvokeFunction"], resources = ["arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev"] }]
  resolvers              = { ping = { type = "Query", field = "ping", data_source = "ds_ping" } }
}
