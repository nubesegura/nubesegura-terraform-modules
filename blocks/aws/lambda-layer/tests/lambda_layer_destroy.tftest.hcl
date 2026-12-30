# Old versions can be left to Terraform.
mock_provider "aws" {}

variables {
  context       = "demo"
  region_code   = "useast2"
  env_type      = "dev"
  descriptor    = "base"
  description   = "Shared libraries"
  runtimes      = ["python3.14"]
  architectures = ["arm64"]
  artifact = {
    bucket     = "example-artifacts"
    key        = "layers/base.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }
}

run "old_versions_not_kept" {
  command = plan

  variables {
    skip_destroy = false
  }

  assert {
    condition     = aws_lambda_layer_version.this.skip_destroy == false
    error_message = "skip_destroy follows the input"
  }
}
