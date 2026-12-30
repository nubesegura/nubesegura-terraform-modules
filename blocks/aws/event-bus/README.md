# event-bus

A custom EventBridge bus that only principals of the same account can publish to, with an event archive.

## Example

```hcl
module "event_bus" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/event-bus?ref=v1.0.0"

  context                = "demo"
  region_code            = "useast2"
  env_type               = "dev"
  archive_retention_days = 30
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one (here `descriptor` is optional: `evb-<region>-<context>-<descriptor>-<env>`). Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- A small `archive_retention_days` shortens the window in which events can be replayed (`0` keeps them without expiry).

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
| [aws_cloudwatch_event_archive.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_archive) | resource |
| [aws_cloudwatch_event_bus.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_bus) | resource |
| [aws_cloudwatch_event_bus_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_bus_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_archive_description"></a> [archive\_description](#input\_archive\_description) | Optional description of the event archive. | `string` | `null` | no |
| <a name="input_archive_retention_days"></a> [archive\_retention\_days](#input\_archive\_retention\_days) | Days the event archive keeps events; 0 keeps them without expiry. | `number` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case descriptor added to the bus and archive names; null keeps the names without it. Changing it replaces the bus and the archive. | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_archive_name"></a> [archive\_name](#output\_archive\_name) | Event archive name. |
| <a name="output_bus_arn"></a> [bus\_arn](#output\_bus\_arn) | Event bus ARN. |
| <a name="output_bus_name"></a> [bus\_name](#output\_bus\_name) | Event bus name. |
<!-- END_TF_DOCS -->
