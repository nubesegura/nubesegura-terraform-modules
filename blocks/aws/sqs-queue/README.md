# sqs-queue

An SQS queue encrypted with a customer managed KMS key (or, when asked, with the key managed by SQS), with a TLS-only policy, optional senders (event rules and S3 buckets), optional long polling, optional redrive to a dead-letter queue and an optional not-empty alarm.

## Example

```hcl
module "sqs_queue" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/sqs-queue?ref=v1.0.0"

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

## S3 event notifications and long polling

`allow_bucket_arns` adds one statement, `AllowS3BucketNotifications`, that lets S3 send messages for those buckets only, and only when they belong to this account. The block does not create the notification: create it in the caller with `depends_on` on the whole queue module, so the policy exists first. The key policy must let `s3.amazonaws.com` use the queue key (`kms:GenerateDataKey` and `kms:Decrypt`).

`receive_wait_seconds` (0 to 20) is the long polling wait of the queue. Both inputs come with v0.10.0.

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- `sqs_managed_encryption = true` (default `false`) replaces your customer managed key with the encryption managed by SQS: you lose the key policy and the record of key use. Give it instead of `kms_key_id`; a call with both or with none is refused.
- Every entry of `allow_rules` lets one more rule send messages. `allow_account_rules = true` and `allow_account_schedules = true` let every rule or schedule of this account and Region send, always with `aws:SourceAccount` and `aws:SourceArn`. Every entry of `allow_bucket_arns` lets one more bucket of this account send.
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
| <a name="input_allow_bucket_arns"></a> [allow\_bucket\_arns](#input\_allow\_bucket\_arns) | Buckets of this account allowed to send their event notifications to the queue (aws:SourceArn and aws:SourceAccount). | `list(string)` | `[]` | no |
| <a name="input_allow_rules"></a> [allow\_rules](#input\_allow\_rules) | Event rules allowed to send messages to the queue, one policy statement each. | `list(object({ sid = string, rule_arn = string }))` | `[]` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key id or ARN of the customer managed key that encrypts the queue. Required unless sqs\_managed\_encryption is true. | `string` | `null` | no |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Id of the queue policy; null writes no Id. | `string` | `null` | no |
| <a name="input_receive_wait_seconds"></a> [receive\_wait\_seconds](#input\_receive\_wait\_seconds) | Seconds a receive call waits for a message (long polling); 0 returns at once. | `number` | `0` | no |
| <a name="input_redrive"></a> [redrive](#input\_redrive) | Redrive to a dead-letter queue; null for none. | `object({ dlq_arn = string, max_receive_count = number })` | `null` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_retention_seconds"></a> [retention\_seconds](#input\_retention\_seconds) | Message retention in seconds. | `number` | `345600` | no |
| <a name="input_sqs_managed_encryption"></a> [sqs\_managed\_encryption](#input\_sqs\_managed\_encryption) | Relaxes the default: true encrypts the queue with the key managed by SQS, so there is no customer managed key, no key policy and no key usage record. Leave kms\_key\_id unset. | `bool` | `false` | no |
| <a name="input_visibility_timeout"></a> [visibility\_timeout](#input\_visibility\_timeout) | Visibility timeout in seconds. | `number` | `30` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the queue was configured with (read by the unit tests of the components). |
| <a name="output_queue_arn"></a> [queue\_arn](#output\_queue\_arn) | Queue ARN. |
| <a name="output_queue_name"></a> [queue\_name](#output\_queue\_name) | Queue name. |
| <a name="output_queue_url"></a> [queue\_url](#output\_queue\_url) | Queue URL. |
<!-- END_TF_DOCS -->
