# s3-bucket

A private S3 bucket: public access blocked, ACLs disabled, versioning on, encryption with a customer managed KMS key and a bucket key, and a TLS-only bucket policy. Lifecycle rules, extra policy statements and EventBridge notifications are optional.

## Example

```hcl
module "s3_bucket" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/s3-bucket?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "uploads"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  lifecycle_rules = [{
    id                                 = "expire-processed"
    prefix                             = "processed/"
    expiration_days                    = 30
    noncurrent_version_expiration_days = 30
  }]
}
```

The name is `bckt-<region_code>-<context>-<descriptor>-<account id>-<env_type>`; the account id is read from the caller identity and the whole name is limited to 63 characters. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Server access logs

This block does not set up server access logs. If you need them (or CloudTrail data events), configure them outside the block.

## A refused destroy removes protections first

Destroying a bucket that still has objects fails when `force_destroy` is false, but Terraform has already removed the settings that depend on the bucket: the TLS-only policy, the public access block, encryption and versioning (suspended), among others. The objects stay, unprotected by those settings. **Apply the configuration again right after a failed destroy**, and never run a destroy to test the protection.

## Lifecycle

By default no object or version expires, so old versions accumulate. Set `lifecycle_rules` to expire them and to abort incomplete uploads.

## Name and key options

`bucket_name` replaces the built name, for a bucket whose name is already fixed; changing it replaces the bucket (with `force_destroy`, its objects are deleted). Exactly one of `kms_key_arn` and `use_service_managed_key = true` is given.

## Inputs that weaken protection

- `use_service_managed_key = true` leaves the control of the key to the service: access to the objects cannot be limited by a key policy.
- `force_destroy = true` deletes every object and version when the bucket is destroyed. It must be applied before the destroy that uses it.
- `policy_statements` can grant access to more principals. Public grants are refused by the public access block; do not grant `s3:PutBucketPolicy`, `s3:PutBucketAcl`, `s3:PutObjectAcl`, `s3:DeleteBucketPolicy` or `s3:PutEncryptionConfiguration` to other accounts.
- `lifecycle_rules` with short expiration days delete data sooner.

The KMS key policy must allow the principals that read and write objects to use the key.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.16 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.37.0, < 7.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.37.0, < 7.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_s3_bucket.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_lifecycle_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_notification.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification) | resource |
| [aws_s3_bucket_ownership_controls.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bucket_name"></a> [bucket\_name](#input\_bucket\_name) | Full bucket name used instead of the built one; null builds it. Changing it on an existing bucket replaces the bucket. | `string` | `null` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_eventbridge_notifications"></a> [eventbridge\_notifications](#input\_eventbridge\_notifications) | Send the object events of the bucket to EventBridge. | `bool` | `false` | no |
| <a name="input_force_destroy"></a> [force\_destroy](#input\_force\_destroy) | Delete every object and version when the bucket is destroyed (data loss); only for environments that are thrown away. | `bool` | `false` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key that encrypts the objects (with a bucket key). Required unless use\_service\_managed\_key is true. | `string` | `null` | no |
| <a name="input_lifecycle_rules"></a> [lifecycle\_rules](#input\_lifecycle\_rules) | Lifecycle rules; a rule without prefix applies to every object. By default no object or version expires. | <pre>list(object({<br/>    id                                     = string<br/>    prefix                                 = optional(string)<br/>    expiration_days                        = optional(number)<br/>    noncurrent_version_expiration_days     = optional(number)<br/>    abort_incomplete_multipart_upload_days = optional(number)<br/>  }))</pre> | `[]` | no |
| <a name="input_policy_statements"></a> [policy\_statements](#input\_policy\_statements) | Statements added after the TLS-only deny. principals is keyed by type (AWS, Service); without resources a statement covers the bucket and its objects. | <pre>list(object({<br/>    sid        = string<br/>    effect     = optional(string, "Allow")<br/>    principals = map(list(string))<br/>    actions    = list(string)<br/>    resources  = optional(list(string))<br/>    condition  = optional(map(map(list(string))), {})<br/>  }))</pre> | `[]` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_use_service_managed_key"></a> [use\_service\_managed\_key](#input\_use\_service\_managed\_key) | true encrypts the objects with the key managed by S3 (AES256) instead of a customer managed key. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bucket_arn"></a> [bucket\_arn](#output\_bucket\_arn) | Bucket ARN. |
| <a name="output_bucket_name"></a> [bucket\_name](#output\_bucket\_name) | Bucket name. |
| <a name="output_bucket_regional_domain_name"></a> [bucket\_regional\_domain\_name](#output\_bucket\_regional\_domain\_name) | Regional domain name of the bucket, for a distribution origin; it does not wait for the bucket policy. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the bucket was configured with (read by the unit tests of the components). |
<!-- END_TF_DOCS -->
