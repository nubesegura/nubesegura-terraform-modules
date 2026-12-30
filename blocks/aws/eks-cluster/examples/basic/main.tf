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

module "eks_cluster" {
  source = "../../"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  kubernetes_version        = "1.33"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  secrets_kms_key_arn       = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"
  log_group_kms_key_arn     = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000002"
  log_retention_days        = 30
}
