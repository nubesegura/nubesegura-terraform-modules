# secret

A Secret Manager secret in one region, with an optional customer managed key, an optional value written through a write-only argument, protection against deletion and one read grant per identity.

## Example

```hcl
module "secret" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/gcp/secret?ref=v1.0.0"

  context    = "demo"
  env_type   = "dev"
  descriptor = "app"
  location   = "us-central1"
  kms_key_id = module.keys.key_ids["data"]

  secret_value         = var.app_key # an ephemeral variable or resource
  secret_value_version = 1

  accessors = {
    app = module.app_account.member
  }
}
```

The name is `sm-<context>-<descriptor>-<env_type>`: secrets are global names, so they carry no region. Labels come from your provider `default_labels`. A runnable configuration is in [examples/basic](examples/basic/).

## The value

`secret_value` is ephemeral and written through a write-only argument, so it is never in the plan or the state. There is no other way to pass a value, and no output returns it.

- **Without `secret_value_version` the secret is created empty.** Its owner writes the value, for example with `gcloud secrets versions add`. Reading a secret without versions fails, so check that one exists before the run that needs it.
- Changing `secret_value_version` adds a version with the current `secret_value` and retires the previous one. A generated ephemeral value is a new one on every change.
- Setting it back to null retires the version that the block wrote.
- A retired version is disabled at once and destroyed 7 days later. Until then an administrator can enable it again.

## Inputs that weaken protection

- `kms_key_id = null` (the default) encrypts with a key managed by Google. With a key, the Secret Manager service agent needs its use before the secret exists.
- `deletion_protection = false` lets Terraform delete the secret, with no recovery. Apply it before the destroy.
- `accessors` can read the value; public members, whole pools and whole clusters are refused. A `principalSet://` that ends in `/namespace/<name>` is accepted and means every pod of that namespace.

## Who read the secret

Google does not record the reads of a secret by default. Turn on the Data Access audit logs (`DATA_READ`) of `secretmanager.googleapis.com` in the project if you need them; this block does not.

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
| [google_secret_manager_secret.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret) | resource |
| [google_secret_manager_secret_iam_member.accessor](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_iam_member) | resource |
| [google_secret_manager_secret_version.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_version) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_accessors"></a> [accessors](#input\_accessors) | Identities that read the value, as a map from a fixed label to the member. | `map(string)` | `{}` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Stop Terraform from deleting the secret. false relaxes it; apply that change before the destroy. A deleted secret cannot be recovered. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key that encrypts the secret, in the same region; the Secret Manager service agent needs its use. null encrypts with a key managed by Google. | `string` | `null` | no |
| <a name="input_location"></a> [location](#input\_location) | Region that stores the secret. It cannot change later. | `string` | n/a | yes |
| <a name="input_secret_value"></a> [secret\_value](#input\_secret\_value) | Value written through a write-only argument, never kept in the plan or the state. Written only when secret\_value\_version is set. | `string` | `null` | no |
| <a name="input_secret_value_version"></a> [secret\_value\_version](#input\_secret\_value\_version) | Version of secret\_value; null leaves the value unmanaged. Changing it adds a new version with the current secret\_value and retires the previous one. | `number` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_secret_id"></a> [secret\_id](#output\_secret\_id) | Short name of the secret. |
| <a name="output_secret_name"></a> [secret\_name](#output\_secret\_name) | Full resource name, projects/<project>/secrets/<secret>. |
<!-- END_TF_DOCS -->
