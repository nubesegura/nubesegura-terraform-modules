output "bucket_name" {
  description = "Bucket name."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "Bucket ARN."
  value       = local.bucket_arn
}

output "bucket_regional_domain_name" {
  description = "Regional domain name of the bucket, for a distribution origin; it does not wait for the bucket policy."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "effective_settings" {
  description = "Settings the bucket was configured with (read by the unit tests of the components)."
  value = {
    sse_algorithm       = one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default[0].sse_algorithm
    versioning          = one(aws_s3_bucket_versioning.this.versioning_configuration).status
    public_access_block = aws_s3_bucket_public_access_block.this.block_public_policy && aws_s3_bucket_public_access_block.this.restrict_public_buckets
    lifecycle_rule_ids  = [for r in var.lifecycle_rules : r.id]
    force_destroy       = aws_s3_bucket.this.force_destroy
    policy_sids         = [for s in concat(local.deny_statements, local.caller_statements) : s.Sid]
  }
}
