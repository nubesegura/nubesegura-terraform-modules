mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "000000000000" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "uploads"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.bucket == "bckt-useast2-demo-uploads-000000000000-dev"
    error_message = "name by formula, account from the caller identity"
  }
  assert {
    condition     = alltrue([aws_s3_bucket_public_access_block.this.block_public_acls, aws_s3_bucket_public_access_block.this.ignore_public_acls, aws_s3_bucket_public_access_block.this.block_public_policy, aws_s3_bucket_public_access_block.this.restrict_public_buckets])
    error_message = "2.1: the four public access blocks"
  }
  assert {
    condition     = one(aws_s3_bucket_ownership_controls.this.rule).object_ownership == "BucketOwnerEnforced" && one(aws_s3_bucket_versioning.this.versioning_configuration).status == "Enabled"
    error_message = "2.1: owner enforced and versioning"
  }
  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.this.rule).bucket_key_enabled && one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).sse_algorithm == "aws:kms" && one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).kms_master_key_id == var.kms_key_arn
    error_message = "2.1: caller key and bucket key"
  }
  assert {
    condition     = length(jsondecode(aws_s3_bucket_policy.this.policy).Statement) == 1 && jsondecode(aws_s3_bucket_policy.this.policy).Statement[0].Effect == "Deny" && jsondecode(aws_s3_bucket_policy.this.policy).Statement[0].Condition.Bool["aws:SecureTransport"] == "false"
    error_message = "2.2: TLS only"
  }
  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.this) == 0
    error_message = "2.3: nothing expires by default"
  }
  assert {
    condition     = length(aws_s3_bucket_notification.this) == 0
    error_message = "2.4: events off by default"
  }
  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "2.5: a bucket with objects is not destroyed by default"
  }
}

# The four lifecycle rules and the Macie statement of the container ingestion bucket.
run "container_ingestion_bucket" {
  command = plan

  variables {
    descriptor = "ecs-ingest"
    lifecycle_rules = [
      { id = "expire-processed", prefix = "processed/", expiration_days = 7, noncurrent_version_expiration_days = 30, abort_incomplete_multipart_upload_days = 7 },
      { id = "expire-rejected", prefix = "rejected/", expiration_days = 14, noncurrent_version_expiration_days = 30, abort_incomplete_multipart_upload_days = 7 },
      { id = "expire-reports", prefix = "reports/", expiration_days = 30, noncurrent_version_expiration_days = 30, abort_incomplete_multipart_upload_days = 7 },
      { id = "expire-noncurrent-versions", noncurrent_version_expiration_days = 30, abort_incomplete_multipart_upload_days = 7 },
    ]
    eventbridge_notifications = true
    force_destroy             = true
    policy_statements = [{
      sid        = "AllowMacieServiceLinkedRole"
      principals = { AWS = ["arn:aws:iam::000000000000:root"] }
      actions    = ["s3:GetObject", "s3:ListBucket", "s3:GetBucketLocation"]
      condition  = { ArnEquals = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/aws-service-role/macie.amazonaws.com/AWSServiceRoleForAmazonMacie"] } }
    }]
  }

  assert {
    condition     = [for r in aws_s3_bucket_lifecycle_configuration.this[0].rule : "${r.id}|${one(r.filter).prefix}|${one(r.noncurrent_version_expiration).noncurrent_days}|${one(r.abort_incomplete_multipart_upload).days_after_initiation}"] == ["expire-processed|processed/|30|7", "expire-rejected|rejected/|30|7", "expire-reports|reports/|30|7", "expire-noncurrent-versions||30|7"]
    error_message = "2.3: the four rules"
  }
  assert {
    condition     = [for r in aws_s3_bucket_lifecycle_configuration.this[0].rule : length(r.expiration) == 0 ? 0 : r.expiration[0].days] == [7, 14, 30, 0]
    error_message = "2.3: expiration per rule, none on the last one"
  }
  assert {
    condition     = jsondecode(aws_s3_bucket_policy.this.policy).Statement[1].Sid == "AllowMacieServiceLinkedRole" && jsondecode(aws_s3_bucket_policy.this.policy).Statement[1].Resource == ["arn:aws:s3:::bckt-useast2-demo-ecs-ingest-000000000000-dev", "arn:aws:s3:::bckt-useast2-demo-ecs-ingest-000000000000-dev/*"]
    error_message = "2.2: added statement on the bucket and its objects"
  }
  assert {
    condition     = aws_s3_bucket_notification.this[0].eventbridge && aws_s3_bucket.this.force_destroy
    error_message = "2.4 and 2.5: both switches"
  }
}

run "deny_with_empty_condition_is_refused" {
  command = plan

  variables {
    policy_statements = [{
      sid        = "DenyAll"
      effect     = "Deny"
      principals = { AWS = ["*"] }
      actions    = ["s3:*"]
      condition  = { Bool = {} }
    }]
  }

  expect_failures = [var.policy_statements]
}
