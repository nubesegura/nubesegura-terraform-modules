# sqs-queue

An SQS queue encrypted with a customer managed KMS key, with a TLS-only policy, optional senders (event rules), optional redrive to a dead-letter queue and an optional not-empty alarm.

## Example

```hcl
module "sqs_queue" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/sqs-queue?ref=v0.1.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "orders"
  kms_key_id  = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  redrive = {
    dlq_arn           = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-orders-dlq-dev"
    max_receive_count = 5
  }

  allow_rules = [{
    sid      = "AllowOrderCreatedRule"
    rule_arn = "arn:aws:events:us-east-2:000000000000:rule/evb-useast2-demo-dev/evr-useast2-demo-order-created-dev"
  }]
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- Every entry of `allow_rules` lets one more rule send messages. `allow_account_rules = true` and `allow_account_schedules = true` let every rule or schedule of this account and Region send, always with `aws:SourceAccount` and `aws:SourceArn`.
- A higher `alarm.threshold` delays the alarm until more messages wait.
- `redrive = null` (the default) keeps failing messages in the queue with no dead-letter queue.
- `alarm = null` (the default) creates no alarm; a low `retention_seconds` drops unprocessed messages sooner.

The KMS key policy must also allow the sending services to use the key.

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
| [aws_cloudwatch_metric_alarm.not_empty](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_sqs_queue.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alarm"></a> [alarm](#input\_alarm) | Alarm on a not-empty queue (used for dead-letter queues); null for none. By default it fires when the visible messages are greater than 0. | <pre>object({<br/>    topic_arn           = string<br/>    description         = string<br/>    comparison_operator = optional(string, "GreaterThanThreshold")<br/>    threshold           = optional(number, 0)<br/>  })</pre> | `null` | no |
| <a name="input_allow_account_rules"></a> [allow\_account\_rules](#input\_allow\_account\_rules) | Allow every event rule of this account and Region to send messages (aws:SourceAccount and aws:SourceArn). | `bool` | `false` | no |
| <a name="input_allow_account_schedules"></a> [allow\_account\_schedules](#input\_allow\_account\_schedules) | Allow every EventBridge Scheduler schedule of this account and Region to send messages (aws:SourceAccount and aws:SourceArn). | `bool` | `false` | no |
| <a name="input_allow_rules"></a> [allow\_rules](#input\_allow\_rules) | Event rules allowed to send messages to the queue, one policy statement each. | `list(object({ sid = string, rule_arn = string }))` | `[]` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key id or ARN of the customer managed key that encrypts the queue. | `string` | n/a | yes |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Id of the queue policy; null writes no Id. | `string` | `null` | no |
| <a name="input_redrive"></a> [redrive](#input\_redrive) | Redrive to a dead-letter queue; null for none. | `object({ dlq_arn = string, max_receive_count = number })` | `null` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_retention_seconds"></a> [retention\_seconds](#input\_retention\_seconds) | Message retention in seconds. | `number` | `345600` | no |
| <a name="input_visibility_timeout"></a> [visibility\_timeout](#input\_visibility\_timeout) | Visibility timeout in seconds. | `number` | `30` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the queue was configured with (read by the unit tests of the components). |
| <a name="output_queue_arn"></a> [queue\_arn](#output\_queue\_arn) | Queue ARN. |
| <a name="output_queue_name"></a> [queue\_name](#output\_queue\_name) | Queue name. |
| <a name="output_queue_url"></a> [queue\_url](#output\_queue\_url) | Queue URL. |
<!-- END_TF_DOCS -->
