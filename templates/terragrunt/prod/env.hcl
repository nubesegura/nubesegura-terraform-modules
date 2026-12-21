# PROD environment configuration. Every difference between environments lives here; the units and
# _envcommon files are identical for every environment. env must be exactly "dev" or "prod" (env-type tag).
locals {
  env        = "prod"
  aws_region = "us-east-2"

  # Example per-environment value; replace with the values your units need.
  log_retention_days = 90
}
