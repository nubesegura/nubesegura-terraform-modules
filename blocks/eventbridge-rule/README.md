# eventbridge-rule

An EventBridge rule with one target, a retry policy and a dead-letter queue. The target and the queue must grant the rule access in their own policies.

Use it with custom event buses only: the `rule_arn` output is wrong for the `default` bus. `event_pattern` accepts only top-level lists of strings (no `detail` filters).

## Example

```hcl
module "eventbridge_rule" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/eventbridge-rule?ref=v0.1.0"

  context         = "demo"
  region_code     = "useast2"
  env_type        = "dev"
  name_descriptor = "order-created"
  description     = "Order events to the order handler"
  bus_name        = "evb-useast2-demo-dev"

  event_pattern = {
    source = ["com.example.orders"]
  }

  target = {
    id          = "order-handler"
    arn         = "arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-orders-dev"
    max_age     = 3600
    max_retries = 10
    dlq_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-orders-dlq-dev"
  }
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- Low `target.max_age` or `target.max_retries` values give up on a delivery sooner and send the event to the dead-letter queue.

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
| [aws_cloudwatch_event_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bus_name"></a> [bus\_name](#input\_bus\_name) | Name of the event bus. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Rule description. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_event_pattern"></a> [event\_pattern](#input\_event\_pattern) | Event pattern: attribute name to the list of accepted values. | `map(list(string))` | n/a | yes |
| <a name="input_name_descriptor"></a> [name\_descriptor](#input\_name\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_target"></a> [target](#input\_target) | Single target with its retry policy and dead-letter queue. | `object({ id = string, arn = string, max_age = number, max_retries = number, dlq_arn = string })` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the rule was configured with (read by the unit tests of the components). |
| <a name="output_rule_arn"></a> [rule\_arn](#output\_rule\_arn) | Rule ARN, computed from the names so policies never form a cycle. |
| <a name="output_rule_name"></a> [rule\_name](#output\_rule\_name) | Rule name. |
<!-- END_TF_DOCS -->
