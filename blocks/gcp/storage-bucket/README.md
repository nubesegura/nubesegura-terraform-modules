# storage-bucket

A private Cloud Storage bucket: uniform access, public access prevention, versioning, soft delete, protection against deletion, an optional customer managed key and grants that can be limited to a prefix.

## Example

```hcl
module "bucket" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/gcp/storage-bucket?ref=v1.0.0"

  context        = "demo"
  region_code    = "uscentral1"
  env_type       = "dev"
  descriptor     = "uploads"
  project_number = var.project_number
  location       = "us-central1"
  kms_key_id     = module.keys.key_ids["data"]

  iam_members = {
    writer = {
      role          = "roles/storage.objectUser"
      member        = module.writer.member
      object_prefix = "incoming/"
    }
  }
}
```

The name is `bckt-<region_code>-<context>-<descriptor>-<project_number>-<env_type>`. Labels come from your provider `default_labels`. A runnable configuration is in [examples/basic](examples/basic/).

## Before you use it

- **A grant with `object_prefix` cannot list.** Cloud Storage checks the listing on the bucket, where the prefix does not match. Add a second grant without prefix, with a custom role that holds only `storage.objects.list`; it shows the names of all the objects, not their content.
- **With `kms_key_id`**, the Cloud Storage service agent needs the use of the key before the bucket exists, and the key must be in the region of the bucket.
- Replaced versions are removed after 90 days and unfinished uploads after 7. Current objects never expire unless you ask.
- Google does not record object reads and writes by default. Turn on the Data Access audit logs of `storage.googleapis.com` in the project if you need them; this block does not.

## Inputs that weaken protection

- `kms_key_id = null` (the default) encrypts with a key managed by Google.
- `deletion_protection = false` lets Terraform delete the bucket. Apply it before the destroy.
- `force_destroy = true` also deletes its objects; it needs `deletion_protection = false`.
- `object_expirations` deletes current objects.
- `iam_members` gives access to more identities; public members, whole pools and whole clusters are refused. A `principalSet://` that ends in `/namespace/<name>` is accepted and means every pod of that namespace.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.16 |
| <a name="requirement_google"></a> [google](#requirement\_google) | >= 8.0.0, < 9.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | >= 8.0.0, < 9.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google_storage_bucket.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket) | resource |
| [google_storage_bucket_iam_member.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Stop Terraform from deleting the bucket. false relaxes it; apply that change before the destroy. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_force_destroy"></a> [force\_destroy](#input\_force\_destroy) | Relaxes protection: delete the objects when the bucket is destroyed. Only for environments that are thrown away. | `bool` | `false` | no |
| <a name="input_iam_members"></a> [iam\_members](#input\_iam\_members) | Grants on this bucket by a fixed label. object\_prefix limits the grant to the objects under it; permissions checked on the bucket, such as listing, do not work through a limited grant. | <pre>map(object({<br/>    role          = string<br/>    member        = string<br/>    object_prefix = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key that encrypts new objects by default, in the region of the bucket; the Cloud Storage service agent needs its use. null encrypts with a key managed by Google. | `string` | `null` | no |
| <a name="input_location"></a> [location](#input\_location) | Region of the bucket. It cannot change later. | `string` | n/a | yes |
| <a name="input_noncurrent_version_expiration_days"></a> [noncurrent\_version\_expiration\_days](#input\_noncurrent\_version\_expiration\_days) | Days before a replaced or deleted version of an object is removed; null keeps every version. | `number` | `90` | no |
| <a name="input_object_expirations"></a> [object\_expirations](#input\_object\_expirations) | Rules that delete current objects after a number of days; a rule without prefixes applies to every object. By default no current object expires. | <pre>list(object({<br/>    days     = number<br/>    prefixes = optional(list(string), [])<br/>  }))</pre> | `[]` | no |
| <a name="input_project_number"></a> [project\_number](#input\_project\_number) | Number of the project, a segment that makes the bucket name unique. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_soft_delete_days"></a> [soft\_delete\_days](#input\_soft\_delete\_days) | Days that a deleted object can be recovered, 7 to 90. | `number` | `30` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bucket_name"></a> [bucket\_name](#output\_bucket\_name) | Bucket name. |
| <a name="output_bucket_url"></a> [bucket\_url](#output\_bucket\_url) | Bucket address, gs://<name>. |
<!-- END_TF_DOCS -->
