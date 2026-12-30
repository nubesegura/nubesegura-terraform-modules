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

module "eks_node_group" {
  source = "../../"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  cluster_name              = "eksc-useast2-demo-dev"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  security_group_ids        = ["sg-00000000000000001", "sg-00000000000000002"]
  instance_types            = ["t4g.medium"]
  scaling                   = { min = 1, desired = 2, max = 3 }
  volume_kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"

  propagated_tags = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}
