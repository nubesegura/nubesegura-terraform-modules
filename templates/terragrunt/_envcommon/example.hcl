# Common settings of the `example` unit, shared by every environment. Copy this file per unit and rename it.
# Values that differ per environment come from env.hcl; invariants stay here or inside the block.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  # Pinned release of the library: always a tag, never a branch or a relative path.
  # Replace <block-name> with a directory under blocks/aws/ and vX.Y.Z with a published tag.
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/<block-name>?ref=vX.Y.Z"
}

inputs = {
  # Example per-environment input, defined in env.hcl.
  log_retention_days = local.env_vars.locals.log_retention_days
}
