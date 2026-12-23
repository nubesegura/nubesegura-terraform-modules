# dynamodb-table

An on-demand DynamoDB table encrypted with a customer managed KMS key, with throttle alarms (on by default) and optional Contributor Insights.

## Example

```hcl
module "dynamodb_table" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/dynamodb-table?ref=v0.1.0"

  context                = "demo"
  region_code            = "useast2"
  env_type               = "dev"
  descriptor             = "orders"
  hash_key               = "id"
  attributes             = [{ name = "id", type = "S" }]
  kms_key_arn            = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  point_in_time_recovery = true
  deletion_protection    = true
  contributor_insights   = false
  alarm_topic_arn        = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- `point_in_time_recovery = false` leaves the table without continuous backups.
- `deletion_protection = false` lets the table and its data be deleted.
- `throttle_alarms = false` creates no throttle alarm and needs no `alarm_topic_arn`; watch throttling some other way.

Encryption with the given key is always on.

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
| [aws_cloudwatch_metric_alarm.throttles](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_dynamodb_contributor_insights.index](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_contributor_insights) | resource |
| [aws_dynamodb_contributor_insights.table](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_contributor_insights) | resource |
| [aws_dynamodb_table.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dynamodb_table) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alarm_topic_arn"></a> [alarm\_topic\_arn](#input\_alarm\_topic\_arn) | ARN of the topic notified by the throttle alarms. Required while throttle\_alarms is true. | `string` | `null` | no |
| <a name="input_attributes"></a> [attributes](#input\_attributes) | Attribute definitions: the keys of the table and of its indexes. | `list(object({ name = string, type = string }))` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_contributor_insights"></a> [contributor\_insights](#input\_contributor\_insights) | Contributor Insights on the table and its indexes. | `bool` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Deletion protection of the table. | `bool` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_global_secondary_indexes"></a> [global\_secondary\_indexes](#input\_global\_secondary\_indexes) | Global secondary indexes (all attributes projected). | `list(object({ name = string, hash_key = string, range_key = optional(string) }))` | `[]` | no |
| <a name="input_hash_key"></a> [hash\_key](#input\_hash\_key) | Name of the partition key attribute. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key that encrypts the table. | `string` | n/a | yes |
| <a name="input_point_in_time_recovery"></a> [point\_in\_time\_recovery](#input\_point\_in\_time\_recovery) | Continuous backups of the table. | `bool` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_throttle_alarms"></a> [throttle\_alarms](#input\_throttle\_alarms) | Throttle alarms of the table and its indexes. false creates none, so throttled requests raise no alarm from this block. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the table was configured with (read by the unit tests of the components). |
| <a name="output_index_arns"></a> [index\_arns](#output\_index\_arns) | Index ARNs by index name. |
| <a name="output_table_arn"></a> [table\_arn](#output\_table\_arn) | Table ARN. |
| <a name="output_table_name"></a> [table\_name](#output\_table\_name) | Table name. |
<!-- END_TF_DOCS -->
