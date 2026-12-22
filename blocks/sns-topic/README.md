# sns-topic

An SNS topic encrypted with a customer managed KMS key, with a TLS-only policy, optional publishers (event rules and CloudWatch alarms of the account) and an optional e-mail subscription.

## Example

```hcl
module "sns_topic" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/sns-topic?ref=v0.1.0"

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

- `publisher_rule_arns` and `allow_cloudwatch_alarms = true` widen who can publish to the topic.
- `email_endpoint` sends every message to that address; it is marked sensitive but is stored in state.

The KMS key policy must also allow the publishing services to use the key.

A key created by `kms-key` cannot be used by a topic that receives events directly from EventBridge: AWS does not support the `aws:SourceAccount` condition for that delivery. Use another key, or wait for a later release.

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
| <a name="input_allow_cloudwatch_alarms"></a> [allow\_cloudwatch\_alarms](#input\_allow\_cloudwatch\_alarms) | Allow the alarms service of this account to publish. | `bool` | `false` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_email_endpoint"></a> [email\_endpoint](#input\_email\_endpoint) | E-mail address of the subscription; null creates no subscription. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_id"></a> [kms\_key\_id](#input\_kms\_key\_id) | Key id or ARN of the customer managed key that encrypts the topic. | `string` | n/a | yes |
| <a name="input_publisher_rule_arns"></a> [publisher\_rule\_arns](#input\_publisher\_rule\_arns) | ARNs of the event rules allowed to publish to the topic. | `list(string)` | `[]` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the topic was configured with (read by the unit tests of the components). |
| <a name="output_topic_arn"></a> [topic\_arn](#output\_topic\_arn) | Topic ARN. |
| <a name="output_topic_name"></a> [topic\_name](#output\_topic\_name) | Topic name. |
<!-- END_TF_DOCS -->
