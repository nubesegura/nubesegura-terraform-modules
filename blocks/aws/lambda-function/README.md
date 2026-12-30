# lambda-function

A Python Lambda function with its own role (permissions boundary and one inline policy), JSON log group, `live` alias, error and throttle alarms and an optional SQS trigger. The package is an object already stored in S3. The permissions boundary policy must already exist in the account.

`create_alias = false` publishes no version and creates no alias: `alias_arn` and `alias_invoke_arn` are null, and the queue mapping and the alarms use the function itself (use `function_arn`). `vpc` and `dead_letter` add the permissions they need to the role: network interface actions, and `sqs:SendMessage` plus the queue key through SQS. `alarms` chooses which alarms exist and their period, threshold, comparison and description; the queue mapping and the alarms keep the same addresses.

The role and its inline policy are named after `service`, plus `role_name_suffix` if set. `role_descriptor` replaces the `service` segment of those two names only (`service = "nat-scheduler"` with `role_descriptor = "nat-fnc"` gives `iamr-<region>-<context>-nat-fnc-<env>`), for a role that other policies already name; the two inputs exclude each other.

**On a function that already exists:** changing `role_name_suffix` or `role_descriptor` replaces the execution role and its inline policy (the role ARN changes, so update the policies that name it), and `create_alias = false` destroys the `live` alias, so whatever invokes the alias ARN stops working.

With `sqs_source`, `statements` must grant `sqs:ReceiveMessage`, `sqs:DeleteMessage` and `sqs:GetQueueAttributes` on the queue, plus `kms:Decrypt` on the queue key.

`stream_source` triggers the function from a DynamoDB or Kinesis stream and reports partial batch failures, so the handler must return the failed items. `statements` must grant the stream read actions, `sqs:SendMessage` on `failure_queue_arn` and the key actions of an encrypted stream or queue. Without `failure_queue_arn`, records that exhaust their retries are dropped.

## Example

```hcl
module "lambda_function" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/lambda-function?ref=v1.0.0"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  service                   = "orders"
  runtime                   = "python3.14"
  architecture              = "arm64"
  memory_mb                 = 256
  timeout_s                 = 10
  tracing                   = true
  log_retention_days        = 30
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  artifact = {
    bucket     = "example-artifacts"
    key        = "functions/orders.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }

  alarm_topic_arn = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- `statements` adds permissions to the function role; wildcard actions or resources widen it up to the permissions boundary.
- `environment` values are stored in the function configuration and in state: never put secrets there.
- `tracing = false` turns active tracing off.
- Fewer entries in `alarms` (or an empty map) and higher thresholds or periods report failures later or not at all.
- `trust_source_account = false` (the default) leaves the role trust without `aws:SourceAccount`.
- A low `log_retention_days` deletes logs sooner.

The log group uses the service-managed encryption key unless `log_group_kms_key_arn` is set.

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
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_metric_alarm.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_lambda_alias.live](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_alias) | resource |
| [aws_lambda_event_source_mapping.queue](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_event_source_mapping) | resource |
| [aws_lambda_event_source_mapping.stream](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_event_source_mapping) | resource |
| [aws_lambda_function.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_function) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alarm_topic_arn"></a> [alarm\_topic\_arn](#input\_alarm\_topic\_arn) | ARN of the topic notified by the error and throttle alarms. | `string` | n/a | yes |
| <a name="input_alarms"></a> [alarms](#input\_alarms) | Alarms to create, keyed errors and/or throttles; an empty map creates none. By default both fire when the sum over 60 seconds is greater than 0. | <pre>map(object({<br/>    period              = optional(number, 60)<br/>    threshold           = optional(number, 0)<br/>    comparison_operator = optional(string, "GreaterThanThreshold")<br/>    description         = optional(string)<br/>  }))</pre> | <pre>{<br/>  "errors": {},<br/>  "throttles": {}<br/>}</pre> | no |
| <a name="input_architecture"></a> [architecture](#input\_architecture) | Instruction set architecture of the function. | `string` | n/a | yes |
| <a name="input_artifact"></a> [artifact](#input\_artifact) | S3 object that holds the function package and its SHA-256 (base64). | `object({ bucket = string, key = string, sha256_b64 = string })` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_create_alias"></a> [create\_alias](#input\_create\_alias) | Publish versions and keep the live alias on the latest one. false creates neither: the alias outputs are null, and the queue mapping and the alarms use the function. | `bool` | `true` | no |
| <a name="input_dead_letter"></a> [dead\_letter](#input\_dead\_letter) | Queue that receives failed asynchronous invocations, with its customer managed key if it has one; the role may send to it and use the key through SQS. null for none. | `object({ queue_arn = string, kms_key_arn = optional(string) })` | `null` | no |
| <a name="input_description"></a> [description](#input\_description) | Description of the function; null for none. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment variables of the function (names and ids only, no secrets). | `map(string)` | `{}` | no |
| <a name="input_handler"></a> [handler](#input\_handler) | Handler of the function. | `string` | `"handler.handler"` | no |
| <a name="input_layers"></a> [layers](#input\_layers) | Layer version ARNs. | `list(string)` | `[]` | no |
| <a name="input_log_group_kms_key_arn"></a> [log\_group\_kms\_key\_arn](#input\_log\_group\_kms\_key\_arn) | ARN of a customer managed key for the log group; its key policy must allow the CloudWatch Logs service for this group. null keeps the service-managed key. | `string` | `null` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log group in days. | `number` | n/a | yes |
| <a name="input_memory_mb"></a> [memory\_mb](#input\_memory\_mb) | Memory size in MB. | `number` | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_role_descriptor"></a> [role\_descriptor](#input\_role\_descriptor) | Kebab-case naming segment that replaces service in the role and inline policy names, for a role named apart from its function; not with role\_name\_suffix. null uses service. | `string` | `null` | no |
| <a name="input_role_name_suffix"></a> [role\_name\_suffix](#input\_role\_name\_suffix) | Kebab-case naming segment placed before the environment in the role and inline policy names (for example fnc); null for none. | `string` | `null` | no |
| <a name="input_runtime"></a> [runtime](#input\_runtime) | Lambda runtime of the function. | `string` | n/a | yes |
| <a name="input_service"></a> [service](#input\_service) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_sqs_source"></a> [sqs\_source](#input\_sqs\_source) | Queue that triggers the alias of the function (the function itself without the alias); null for none. | `object({ queue_arn = string, batch_size = number, maximum_concurrency = number, maximum_batching_window_s = number })` | `null` | no |
| <a name="input_statements"></a> [statements](#input\_statements) | Statements of the inline policy; the own-log statement and the conditional trace statement are added by the block. | `list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))` | `[]` | no |
| <a name="input_stream_source"></a> [stream\_source](#input\_stream\_source) | Table or data stream that triggers the alias of the function (the function itself without the alias), with partial batch failures reported; statements must grant the stream, failure queue and key permissions. null for none. | <pre>object({<br/>    stream_arn                = string<br/>    batch_size                = number<br/>    maximum_retry_attempts    = number<br/>    starting_position         = optional(string, "LATEST")<br/>    maximum_batching_window_s = optional(number, 0)<br/>    bisect_on_error           = optional(bool, true)<br/>    filter_patterns           = optional(list(string), [])<br/>    failure_queue_arn         = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_timeout_s"></a> [timeout\_s](#input\_timeout\_s) | Timeout in seconds. | `number` | n/a | yes |
| <a name="input_tracing"></a> [tracing](#input\_tracing) | Active tracing; false passes the trace header through. | `bool` | n/a | yes |
| <a name="input_trust_source_account"></a> [trust\_source\_account](#input\_trust\_source\_account) | Add the aws:SourceAccount condition (this account) to the trust policy of the role. | `bool` | `false` | no |
| <a name="input_vpc"></a> [vpc](#input\_vpc) | Subnets and security groups of a function inside a VPC; the role gets the network interface permissions. null keeps it outside. | `object({ subnet_ids = list(string), security_group_ids = list(string) })` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alias_arn"></a> [alias\_arn](#output\_alias\_arn) | ARN of the live alias; null without it. |
| <a name="output_alias_invoke_arn"></a> [alias\_invoke\_arn](#output\_alias\_invoke\_arn) | Invoke ARN of the live alias; null without it. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the function was configured with (read by the unit tests of the components). |
| <a name="output_function_arn"></a> [function\_arn](#output\_function\_arn) | Unqualified function ARN. |
| <a name="output_function_name"></a> [function\_name](#output\_function\_name) | Function name. |
| <a name="output_invoke_arn"></a> [invoke\_arn](#output\_invoke\_arn) | Invoke ARN of the unqualified function. |
| <a name="output_log_group_arn"></a> [log\_group\_arn](#output\_log\_group\_arn) | Log group ARN. |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | Execution role ARN. |
| <a name="output_stream_mapping_id"></a> [stream\_mapping\_id](#output\_stream\_mapping\_id) | Id of the stream event source mapping; null without stream\_source. |
<!-- END_TF_DOCS -->
