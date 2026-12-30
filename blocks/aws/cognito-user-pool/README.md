# cognito-user-pool

A Cognito user pool and its public app clients. Only an administrator creates and recovers users, passwords need four character classes, and no client has a secret.

## Example

```hcl
module "cognito_user_pool" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/cognito-user-pool?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"

  clients = { web = {} }
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Changes that replace the pool

Treat these as replacing the pool, which deletes every user: `username_attributes`, `username_case_sensitive`, `context`, `region_code`, `env_type` and `descriptor` (the name). The provider documentation does not say which arguments force a new pool, so this list is not confirmed by it: read the plan before any apply. `deletion_protection = true` makes Cognito refuse the deletion; it does not protect the clients, and removing a key of `clients` deletes that client and its id.

## No client secret

The block has no input or output for a secret and generates none. A client that needs one is managed outside Terraform, because the provider would keep its secret in the state. For the same reason do not import a confidential client into this block.

## Inputs that weaken protection

- `deletion_protection = false` lets the pool be deleted.
- `mfa_configuration = "OPTIONAL"` or `"OFF"` lets users sign in with a password only.
- `ALLOW_USER_PASSWORD_AUTH` sends the password to the service, instead of the SRP proof of the default.
- Long `refresh_token_hours` keep a stolen token usable longer.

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
| [aws_cognito_user_pool.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool) | resource |
| [aws_cognito_user_pool_client.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool_client) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_clients"></a> [clients](#input\_clients) | Public app clients (never with a secret). The key is the Terraform address and must stay stable; at most one client has no descriptor. | <pre>map(object({<br/>    descriptor          = optional(string)<br/>    explicit_auth_flows = optional(list(string), ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"])<br/>    access_token_hours  = optional(number, 1)<br/>    id_token_hours      = optional(number, 1)<br/>    refresh_token_hours = optional(number, 24)<br/>  }))</pre> | `{}` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Deletion protection of the pool. false lets the pool and every user in it be deleted. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case naming segment of the pool; null leaves it out. Changing it changes the pool name. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_mfa_configuration"></a> [mfa\_configuration](#input\_mfa\_configuration) | ON, OPTIONAL or OFF, with an authenticator app. OFF leaves sign-in with a password only. | `string` | `"ON"` | no |
| <a name="input_password_minimum_length"></a> [password\_minimum\_length](#input\_password\_minimum\_length) | Minimum password length, 12 to 99. All four character classes are always required. | `number` | `12` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_user_pool_tier"></a> [user\_pool\_tier](#input\_user\_pool\_tier) | Feature plan of the pool: LITE, ESSENTIALS or PLUS. | `string` | `"LITE"` | no |
| <a name="input_username_attributes"></a> [username\_attributes](#input\_username\_attributes) | Attributes used to sign in: email and/or phone\_number. Fixed for the life of the pool. | `list(string)` | <pre>[<br/>  "email"<br/>]</pre> | no |
| <a name="input_username_case_sensitive"></a> [username\_case\_sensitive](#input\_username\_case\_sensitive) | Case sensitivity of user names; null writes no setting. Fixed for the life of the pool. | `bool` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_client_ids"></a> [client\_ids](#output\_client\_ids) | Client ids by the key of clients. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the pool was configured with (read by the unit tests of the components). |
| <a name="output_issuer_url"></a> [issuer\_url](#output\_issuer\_url) | Issuer of the tokens of the pool. |
| <a name="output_user_pool_arn"></a> [user\_pool\_arn](#output\_user\_pool\_arn) | ARN of the pool. |
| <a name="output_user_pool_id"></a> [user\_pool\_id](#output\_user\_pool\_id) | Id of the pool. |
<!-- END_TF_DOCS -->
