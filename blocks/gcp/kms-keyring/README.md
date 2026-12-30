# kms-keyring

A Cloud KMS key ring with its symmetric keys: rotation every 90 days, 30 days before a destroyed version is gone, protection against deletion, and one grant per identity that uses or administers a key.

## Example

```hcl
module "keys" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/gcp/kms-keyring?ref=v1.0.0"

  context     = "demo"
  region_code = "uscentral1"
  env_type    = "dev"
  location    = "us-central1"

  keys = {
    data = {
      encrypter_decrypters = {
        storage = "serviceAccount:service-<project number>@gs-project-accounts.iam.gserviceaccount.com"
      }
    }
  }
}
```

The ring is `kr-<region_code>-<context>[-<descriptor>]-<env_type>`; each key has the name you give it in `keys`. Labels come from your provider `default_labels`; a key ring takes none. A runnable configuration is in [examples/basic](examples/basic/).

## Before you use it

- **The keys and the ring cannot be destroyed with Terraform**, in any environment. Keep them in a unit that your removal skips. Google Cloud never deletes a key ring, so the same name cannot be created twice in a project.
- A service agent must exist before it gets a grant. The first use of a service creates it, or `google_project_service_identity` of the beta provider.
- **Google does not record the use of a key by default.** Turn on the Data Access audit logs of `cloudkms.googleapis.com` in the project if you need them; this block does not.
- Use the `key_ids` output, not a name you build: it waits for the grants.
- `encrypter_decrypters` and `admins` are maps from a label of your choice to the member, so a member that is only known at apply does not break the plan.

## Inputs that weaken protection

- Each entry of `encrypter_decrypters` can read all the data encrypted with that key.
- `admins` cannot encrypt or decrypt, but can grant that right to anyone, and can destroy key versions.
- A `principalSet://` that ends in `/namespace/<name>` is accepted and means every pod of that namespace; whole pools and whole clusters are refused.
- `rotation_days` can only be shortened.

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
| [google_kms_crypto_key.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/kms_crypto_key) | resource |
| [google_kms_crypto_key_iam_member.encrypter_decrypter](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/kms_crypto_key_iam_member) | resource |
| [google_kms_key_ring.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/kms_key_ring) | resource |
| [google_kms_key_ring_iam_member.admin](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/kms_key_ring_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_admins"></a> [admins](#input\_admins) | Identities that administer the keys of the ring, as a map from a fixed label to the member. The role does not encrypt or decrypt, but its holder can grant that right. | `map(string)` | `{}` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case naming segment placed before the environment; null for none. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_keys"></a> [keys](#input\_keys) | Keys of the ring by name. encrypter\_decrypters are the only identities that use the key, usually the service agents of the services that encrypt with it: a map from a fixed label to the member. | <pre>map(object({<br/>    rotation_days        = optional(number, 90)<br/>    protection_level     = optional(string, "SOFTWARE")<br/>    encrypter_decrypters = optional(map(string), {})<br/>  }))</pre> | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Region of the key ring; it must be the region of the data that the keys encrypt. It cannot change later. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_key_ids"></a> [key\_ids](#output\_key\_ids) | Full id of each key by name. It waits for the grants, so a service that uses a key finds its permission ready. |
| <a name="output_key_ring_id"></a> [key\_ring\_id](#output\_key\_ring\_id) | Full id of the key ring. |
| <a name="output_key_ring_name"></a> [key\_ring\_name](#output\_key\_ring\_name) | Name of the key ring. |
<!-- END_TF_DOCS -->
