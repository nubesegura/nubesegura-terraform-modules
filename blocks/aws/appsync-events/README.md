# appsync-events

An AWS AppSync Events API with channel namespaces, its encrypted log group and the role that writes it. Connections and messages need Cognito or IAM; there is no API key mode.

## Example

```hcl
module "appsync_events" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/appsync-events?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "live"

  cognito                   = { user_pool_id = "us-east-2_Example00", allowed_client_ids = ["exampleclientid0000000000a"] }
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  namespaces                = { updates = { code_handlers = null } }
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

By default only IAM identities publish and only users of the accepted app clients subscribe. `http_domain` and `realtime_domain` are read from the `dns` map of the provider without regard to case, and a missing one is an error: a test with a simulated provider must set `dns` on `aws_appsync_api.this`.

## Inputs that weaken protection

- A namespace with `code_handlers = null` lets every user of the accepted app clients subscribe to all of its channels; check groups or paths in the handlers.
- `AMAZON_COGNITO_USER_POOLS` in `publish_auth_modes` lets users publish.

Logs are written at `ERROR` level only. The permissions boundary policy must already exist in the account.

The logs role allows `kms:GenerateDataKey*` on the log key only, through CloudWatch Logs. The wildcard is deliberate: it keeps parity with the CloudFormation form of this role, and no documentation at hand shows that AppSync needs only one of the actions.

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
| [aws_appsync_api.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_api) | resource |
| [aws_appsync_channel_namespace.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_channel_namespace) | resource |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_iam_role.logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cognito"></a> [cognito](#input\_cognito) | User pool of the same Region and the app clients of it that are accepted. The block builds an anchored expression from the ids. | `object({ user_pool_id = string, allowed_client_ids = list(string) })` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key of the log group; its key policy must allow the CloudWatch Logs service for it. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log group in days. | `number` | n/a | yes |
| <a name="input_logs_role_descriptor"></a> [logs\_role\_descriptor](#input\_logs\_role\_descriptor) | Naming segment of the logs role; null uses <descriptor>-logs. | `string` | `null` | no |
| <a name="input_namespaces"></a> [namespaces](#input\_namespaces) | Channel namespaces keyed by name: handler code (null for none) and the modes that may publish and subscribe. Without handlers, every user of the accepted app clients reaches every channel of the namespace. | <pre>map(object({<br/>    code_handlers        = string<br/>    publish_auth_modes   = optional(list(string), ["AWS_IAM"])<br/>    subscribe_auth_modes = optional(list(string), ["AMAZON_COGNITO_USER_POOLS"])<br/>  }))</pre> | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_api_arn"></a> [api\_arn](#output\_api\_arn) | Events API ARN, for publish and subscribe policies. |
| <a name="output_api_id"></a> [api\_id](#output\_api\_id) | Events API id. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the block was configured with (read by the unit tests of the components). |
| <a name="output_http_domain"></a> [http\_domain](#output\_http\_domain) | HTTP host of the Events API. |
| <a name="output_log_group_name"></a> [log\_group\_name](#output\_log\_group\_name) | Log group of the API. |
| <a name="output_namespace_arns"></a> [namespace\_arns](#output\_namespace\_arns) | Namespace ARNs by name. |
| <a name="output_realtime_domain"></a> [realtime\_domain](#output\_realtime\_domain) | Real-time host of the Events API. |
<!-- END_TF_DOCS -->
