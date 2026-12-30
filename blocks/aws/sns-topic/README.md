# sns-topic

An SNS topic encrypted with a customer managed KMS key (unless you opt out), with a TLS-only policy, optional publishers (event rules and CloudWatch alarms of the account) and an optional e-mail subscription.

## Example

```hcl
module "sns_topic" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/sns-topic?ref=v1.0.0"

  context                 = "demo"
  region_code             = "useast2"
  env_type                = "dev"
  descriptor              = "alarms"
  kms_key_id              = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  allow_cloudwatch_alarms = true
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- `disable_kms_encryption = true` (off by default) creates the topic without a key: messages are not encrypted at rest with KMS. Leave `kms_key_id` unset then. The TLS-only policy stays.
- `publisher_rule_arns`, `allow_cloudwatch_alarms = true`, `allow_account_rules = true` and `allow_account_alarms = true` widen who can publish to the topic. The last two allow every rule or alarm of this account and Region, always with `aws:SourceAccount` and `aws:SourceArn`.
- `email_endpoint` sends every message to that address; it is marked sensitive but is stored in state.

The KMS key policy must also allow the publishing services to use the key.

EventBridge rules can publish to an encrypted topic only if the key policy lets the EventBridge service use the key without `aws:SourceAccount` ([Amazon SNS key management](https://docs.aws.amazon.com/sns/latest/dg/sns-key-management.html)). With the `kms-key` block that is `allow_events_without_source_account`, off by default; read what it relaxes before turning it on.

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
| [aws_sns_topic.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy) | resource |
| [aws_sns_topic_subscription.email](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_allow_account_alarms"></a> [allow\_account\_alarms](#input\_allow\_account\_alarms) | Allow every alarm of this account and Region to publish (aws:SourceAccount and aws:SourceArn). Replaces allow\_cloudwatch\_alarms: set only one of the two. | `bool` | `false` | no |
| <a name="input_allow_account_rules"></a> [allow\_account\_rules](#input\_allow\_account\_rules) | Allow every event rule of this account and Region to publish (aws:SourceAccount and aws:SourceArn). | `bool` | `false` | no |
| <a name="input_allow_cloudwatch_alarms"></a> [allow\_cloudwatch\_alarms](#input\_allow\_cloudwatch\_alarms) | Allow the alarms service of this account to publish. | `bool` | `false` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_disable_kms_encryption"></a> [disable\_kms\_encryption](#input\_disable\_kms\_encryption) | Create the topic without a KMS key: messages are not encrypted at rest with KMS. | `bool` | `false` | no |
| <a name="input_email_endpoint"></a> [email\_endpoint](#input\_email\_endpoint) | E-mail address of the subscription; null creates no subscription. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key id or ARN of the customer managed key that encrypts the topic. Required unless disable\_kms\_encryption is true. | `string` | `null` | no |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Id of the topic policy; null builds it from the descriptor. | `string` | `null` | no |
| <a name="input_publisher_rule_arns"></a> [publisher\_rule\_arns](#input\_publisher\_rule\_arns) | ARNs of the event rules allowed to publish to the topic. | `list(string)` | `[]` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the topic was configured with (read by the unit tests of the components). |
| <a name="output_topic_arn"></a> [topic\_arn](#output\_topic\_arn) | Topic ARN. |
| <a name="output_topic_name"></a> [topic\_name](#output\_topic\_name) | Topic name. |
<!-- END_TF_DOCS -->
