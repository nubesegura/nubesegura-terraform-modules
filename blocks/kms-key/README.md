# kms-key

A customer managed KMS key with rotation and its alias. The key policy gives administration to the account, usage only through the listed services and data key use to the listed service principals.

## Example

```hcl
module "kms_key" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/kms-key?ref=v0.1.0"

  context              = "demo"
  region_code          = "useast2"
  env_type             = "dev"
  description          = "Data key of the demo workload"
  deletion_window_days = 30
  via_services         = ["sqs", "sns", "dynamodb"]
  service_producers    = ["cloudwatch.amazonaws.com"]
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- A short `deletion_window_days` (minimum 7) leaves less time to cancel a scheduled deletion; data encrypted with a deleted key cannot be recovered.
- Every entry of `via_services` and `service_producers` widens who can use the key.

Pass at least one entry in `via_services` and in `service_producers`.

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
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_window_days"></a> [deletion\_window\_days](#input\_deletion\_window\_days) | Waiting period before a scheduled key deletion takes effect, 7 to 30 days. | `number` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Description of the key. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_service_producers"></a> [service\_producers](#input\_service\_producers) | Service principals that produce encrypted data with the key (for example the events and alarms services). | `list(string)` | n/a | yes |
| <a name="input_via_services"></a> [via\_services](#input\_via\_services) | Short names of the services allowed through kms:ViaService, for example the queue, topic and table services. | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alias_name"></a> [alias\_name](#output\_alias\_name) | Alias of the key. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the key was configured with (read by the unit tests of the components). |
| <a name="output_key_arn"></a> [key\_arn](#output\_key\_arn) | Key ARN. |
| <a name="output_key_id"></a> [key\_id](#output\_key\_id) | Key id. |
<!-- END_TF_DOCS -->
