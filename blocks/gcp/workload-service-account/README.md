# workload-service-account

A Google service account for one workload or pipeline, without keys, with grants on the account itself: who signs in as it, who attaches it to a resource and who administers it.

## Example

```hcl
module "worker" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/gcp/workload-service-account?ref=v1.0.0"

  context     = "demo"
  env_type    = "dev"
  descriptor  = "worker"
  description = "Runs the worker of demo"

  iam_members = {
    kubernetes = {
      role   = "roles/iam.workloadIdentityUser"
      member = "serviceAccount:<project id>.svc.id.goog[<namespace>/<service account>]"
    }
  }
}
```

The name is `sa-<context>-<descriptor>-<env_type>`, 30 characters at most. Service accounts take no labels. A runnable configuration is in [examples/basic](examples/basic/).

## Before you use it

- The block creates no key and has no input for one. A pipeline signs in through workload identity federation, a pod through its Kubernetes service account.
- The account starts without any right on other resources. Grant them where the resource lives, with the `member` output.
- One configuration can create the account and another can add its grants, with `google_service_account_iam_member` on the `name` output. The second one needs `roles/iam.serviceAccountAdmin` on this account only, never on the project.

## Inputs that weaken protection

`deletion_protection = false` lets Terraform delete the account. Apply it before the destroy, or before a change of name. An account created again with the same name is another identity: its old grants do not work.

Every entry of `iam_members` lets someone act as the account:

- `roles/iam.workloadIdentityUser`: signs in as it. A whole identity pool or cluster is refused; name one principal or one attribute value. A `principalSet://` that ends in `/namespace/<name>` is accepted and means every pod of that namespace.
- `roles/iam.serviceAccountUser`: attaches it to a resource, for example to the nodes of a cluster, and so uses its rights.
- `roles/iam.serviceAccountAdmin`: can grant itself or others the two above.
- Any other role, such as the ones that create keys or tokens, is refused.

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
| [google_service_account.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account_iam_member.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Stop Terraform from deleting the account. false relaxes it; apply that change before the destroy. An account created again with the same name is another identity and loses its grants. | `bool` | `true` | no |
| <a name="input_description"></a> [description](#input\_description) | What the account is for, 1 to 256 characters. | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the account inside the workload (naming segment). The whole name has 30 characters at most. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_iam_members"></a> [iam\_members](#input\_iam\_members) | Who can act on this account, by a fixed label: roles/iam.workloadIdentityUser to sign in as it, roles/iam.serviceAccountUser to attach it to a resource, roles/iam.serviceAccountAdmin to administer it (its holder can grant itself the other two). | <pre>map(object({<br/>    role   = string<br/>    member = string<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_account_id"></a> [account\_id](#output\_account\_id) | Short name of the account. |
| <a name="output_email"></a> [email](#output\_email) | Address of the account. |
| <a name="output_member"></a> [member](#output\_member) | The account as an IAM member, serviceAccount:<address>. |
| <a name="output_name"></a> [name](#output\_name) | Full resource name, projects/<project>/serviceAccounts/<address>; other configurations add their grants on it. |
<!-- END_TF_DOCS -->
