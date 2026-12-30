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

module "eks_pod_identity" {
  source = "../../"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  descriptor                = "orders"
  cluster_name              = "eks-useast2-demo-dev"
  namespace                 = "orders"
  service_account           = "orders"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  statements = [{
    sid       = "ReadTheApplicationSecret"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:us-east-2:000000000000:secret:sm-useast2-demo-orders-dev-AbCdEf"]
  }]
}
