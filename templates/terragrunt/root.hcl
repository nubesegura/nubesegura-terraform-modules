locals {
  # Read environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env      = local.env_vars.locals.env

  # Read regional variables if present, fall back to env.hcl
  region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl", find_in_parent_folders("env.hcl")))
  region      = try(local.region_vars.locals.aws_region, local.env_vars.locals.aws_region)

  # Naming convention: <acronym>-<region>-<context>[-<descriptor>]-<env-type>.
  context     = read_terragrunt_config("${get_parent_terragrunt_dir()}/naming.hcl").locals.context
  region_code = replace(local.region, "-", "")

  # State bucket and account come from the environment with no default. An empty value stops the run.
  state_bucket = get_env("TG_STATE_BUCKET")
  checked_state_bucket = (
    local.state_bucket != "" ? local.state_bucket :
    tonumber("owner action: the state bucket name TG_STATE_BUCKET is empty")
  )
  account_id = get_env("AWS_ACCOUNT_ID")
  checked_account_id = (
    local.account_id != "" ? local.account_id :
    tonumber("owner action: the account id AWS_ACCOUNT_ID is empty")
  )

  # Mandatory business tags (team standard). Replace the placeholders; repo-name is the GitHub repository name.
  mandatory_tags = {
    "team-owner"   = "<team-owner>"
    "project-name" = "<project-name>"
    "app-name"     = "<app-name>"
    "repo-name"    = "<repo-name>"
    "env-type"     = local.env
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF2
provider "aws" {
  region              = "${local.region}"
  allowed_account_ids = ["${local.checked_account_id}"]

  default_tags {
    tags = {
      "team-owner"   = "${local.mandatory_tags["team-owner"]}"
      "project-name" = "${local.mandatory_tags["project-name"]}"
      "app-name"     = "${local.mandatory_tags["app-name"]}"
      "repo-name"    = "${local.mandatory_tags["repo-name"]}"
      "env-type"     = "${local.mandatory_tags["env-type"]}"
    }
  }
}
EOF2
}

# Plain S3 backend: the bucket is owned by the account baseline and is never created or tagged here.
# Its name comes from TG_STATE_BUCKET (no default).
generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF2
terraform {
  backend "s3" {
    bucket = "${local.checked_state_bucket}"
    # Forward slashes on every OS: on Windows path_relative_to_include() returns backslashes.
    key          = "${local.mandatory_tags["repo-name"]}/${replace(path_relative_to_include(), "\\", "/")}/terraform.tfstate"
    region       = "${local.region}"
    encrypt      = true
    use_lockfile = true
  }
}
EOF2
}

# Naming inputs shared by every unit (merged with the unit and common inputs).
inputs = {
  context     = local.context
  region_code = local.region_code
  env_type    = local.env
}
