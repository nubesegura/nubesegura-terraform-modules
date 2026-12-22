mock_provider "aws" {}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
}

run "safe_defaults_with_required_inputs_only" {
  command = plan

  assert {
    condition     = aws_ecr_repository.this.name == "ecr-useast2-demo-ecs-add-dev" && aws_ecr_repository.this.image_tag_mutability == "IMMUTABLE" && one(aws_ecr_repository.this.image_scanning_configuration).scan_on_push && one(aws_ecr_repository.this.encryption_configuration).encryption_type == "KMS" && one(aws_ecr_repository.this.encryption_configuration).kms_key == var.kms_key_arn
    error_message = "immutable tags, scan on push, encrypted with the given key"
  }
  assert {
    condition     = jsondecode(aws_ecr_lifecycle_policy.this.policy).rules[0].selection.countNumber == 10 && jsondecode(aws_ecr_lifecycle_policy.this.policy).rules[0].selection.countType == "imageCountMoreThan"
    error_message = "the newest 10 images are kept"
  }
  assert {
    condition     = !aws_ecr_repository.this.force_delete
    error_message = "a repository with images is not destroyed"
  }
}

run "development_values" {
  command = plan

  variables {
    images_to_keep = 5
    force_delete   = true
  }

  assert {
    condition     = aws_ecr_repository.this.force_delete && jsondecode(aws_ecr_lifecycle_policy.this.policy).rules[0].selection.countNumber == 5
    error_message = "dev values of the registry template"
  }
}

run "alias_key_is_rejected" {
  command = plan

  variables {
    kms_key_arn = "arn:aws:kms:us-east-2:000000000000:alias/demo"
  }

  expect_failures = [var.kms_key_arn]
}

run "null_keeps_the_defaults" {
  command = plan

  variables {
    images_to_keep = null
    force_delete   = null
  }

  assert {
    condition     = !aws_ecr_repository.this.force_delete && jsondecode(aws_ecr_lifecycle_policy.this.policy).rules[0].selection.countNumber == 10
    error_message = "null keeps the safe defaults"
  }
}
