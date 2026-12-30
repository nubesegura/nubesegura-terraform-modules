# appsync-graphql

An AWS AppSync GraphQL API with Cognito authorization, Lambda and DynamoDB data sources, unit resolvers, its encrypted log group and one role for the logs and one for the data sources.

## Example

```hcl
module "appsync_graphql" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/appsync-graphql?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "live"

  cognito                   = { user_pool_id = "us-east-2_Example00", allowed_client_ids = ["exampleclientid0000000000a"] }
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  schema               = "type Query { ping: String }"
  query_depth_limit    = 5
  resolver_count_limit = 10
  tracing              = true

  lambda_data_sources    = { ds_ping = { function_arn = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev" } }
  data_source_statements = [{ sid = "InvokePing", actions = ["lambda:InvokeFunction"], resources = ["arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-ping-dev"] }]
  resolvers              = { ping = { type = "Query", field = "ping", data_source = "ds_ping" } }
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

The schema is managed by the API resource. A resolver with `code = null` calls a Lambda data source directly. Every authenticated user of the accepted app clients is allowed by default: check groups and ownership in the schema directives or in the resolvers.

## Inputs that weaken protection

- `introspection = true` lets clients read the schema.
- Wide `data_source_statements` widen what the data source role can do, up to the permissions boundary.
- High `query_depth_limit` or `resolver_count_limit` allow more expensive requests.

Logs are written at `ERROR` level without verbose content. The permissions boundary policy must already exist in the account.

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
| [aws_appsync_datasource.dynamodb](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_datasource) | resource |
| [aws_appsync_datasource.lambda](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_datasource) | resource |
| [aws_appsync_graphql_api.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_graphql_api) | resource |
| [aws_appsync_resolver.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appsync_resolver) | resource |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_iam_role.data_source](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.data_source](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy.logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cognito"></a> [cognito](#input\_cognito) | User pool of the same Region and the app clients of it that are accepted. The block builds an anchored expression from the ids. | `object({ user_pool_id = string, allowed_client_ids = list(string) })` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_data_source_role_descriptor"></a> [data\_source\_role\_descriptor](#input\_data\_source\_role\_descriptor) | Naming segment of the data source role; null uses <descriptor>-gql-ds. | `string` | `null` | no |
| <a name="input_data_source_statements"></a> [data\_source\_statements](#input\_data\_source\_statements) | Statements of the policy of the data source role: what the data sources may call. Required with data sources. | `list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))` | `[]` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_dynamodb_data_sources"></a> [dynamodb\_data\_sources](#input\_dynamodb\_data\_sources) | DynamoDB data sources keyed by data source name. | `map(object({ table_name = string }))` | `{}` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_introspection"></a> [introspection](#input\_introspection) | Let clients read the schema through introspection; false by default. | `bool` | `false` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key of the log group; its key policy must allow the CloudWatch Logs service for it. | `string` | n/a | yes |
| <a name="input_lambda_data_sources"></a> [lambda\_data\_sources](#input\_lambda\_data\_sources) | Lambda data sources keyed by data source name. | `map(object({ function_arn = string }))` | `{}` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log group in days. | `number` | n/a | yes |
| <a name="input_logs_role_descriptor"></a> [logs\_role\_descriptor](#input\_logs\_role\_descriptor) | Naming segment of the logs role; null uses <descriptor>-gql-logs. | `string` | `null` | no |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_query_depth_limit"></a> [query\_depth\_limit](#input\_query\_depth\_limit) | Maximum nesting depth of a query, 1 to 75. | `number` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_resolver_count_limit"></a> [resolver\_count\_limit](#input\_resolver\_count\_limit) | Maximum resolvers that one request may run, 1 to 10000. | `number` | n/a | yes |
| <a name="input_resolvers"></a> [resolvers](#input\_resolvers) | Unit resolvers keyed by a name of your choice. code is APPSYNC\_JS; null calls a Lambda data source directly. | `map(object({ type = string, field = string, data_source = string, code = optional(string) }))` | `{}` | no |
| <a name="input_schema"></a> [schema](#input\_schema) | GraphQL schema definition. | `string` | n/a | yes |
| <a name="input_tracing"></a> [tracing](#input\_tracing) | X-Ray tracing of the API. | `bool` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_api_arn"></a> [api\_arn](#output\_api\_arn) | GraphQL API ARN. |
| <a name="output_api_id"></a> [api\_id](#output\_api\_id) | GraphQL API id. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the block was configured with (read by the unit tests of the components). |
| <a name="output_graphql_url"></a> [graphql\_url](#output\_graphql\_url) | GraphQL endpoint. |
| <a name="output_log_group_name"></a> [log\_group\_name](#output\_log\_group\_name) | Log group of the API. |
| <a name="output_realtime_url"></a> [realtime\_url](#output\_realtime\_url) | Real-time endpoint of subscriptions. |
<!-- END_TF_DOCS -->
