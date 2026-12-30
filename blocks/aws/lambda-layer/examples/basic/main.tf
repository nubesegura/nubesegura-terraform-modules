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

module "lambda_layer" {
  source = "../../"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "shared"
  description = "Shared libraries"

  artifact = {
    bucket     = "example-artifacts"
    key        = "layers/shared.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }

  runtimes      = ["python3.14"]
  architectures = ["arm64"]
}
