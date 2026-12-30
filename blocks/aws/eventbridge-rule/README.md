# eventbridge-rule

An EventBridge rule with one target, a retry policy and a dead-letter queue. The target and the queue must grant the rule access in their own policies.

Give the pattern in exactly one of two forms: `event_pattern` (top-level lists of strings) or `event_pattern_json` (JSON text for nested patterns: `detail`, `prefix`, `wildcard`, `$or`).

Optional inputs: `target_role_arn` (role EventBridge assumes), `ecs_target` (Fargate task; needs the role, and `target.arn` is the cluster) and `input_transformer` (without it the raw event is sent). The role and its policy stay with the caller.

## Example

```hcl
module "eventbridge_rule" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/eventbridge-rule?ref=v1.0.0"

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
- `ecs_target.assign_public_ip = true` gives the started task a public address.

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
| <a name="input_ecs_target"></a> [ecs\_target](#input\_ecs\_target) | ECS Fargate task started by the rule (target.arn is the cluster). assign\_public\_ip = true gives the task a public address and weakens the default. | <pre>object({<br/>    task_definition_arn     = string<br/>    subnet_ids              = list(string)<br/>    security_group_ids      = list(string)<br/>    task_count              = optional(number, 1)<br/>    platform_version        = optional(string, "LATEST")<br/>    assign_public_ip        = optional(bool, false)<br/>    propagate_tags          = optional(string)<br/>    enable_ecs_managed_tags = optional(bool, false)<br/>    tags                    = optional(map(string))<br/>  })</pre> | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_event_pattern"></a> [event\_pattern](#input\_event\_pattern) | Event pattern: attribute name to the list of accepted values. Use this or event\_pattern\_json. | `map(list(string))` | `null` | no |
| <a name="input_event_pattern_json"></a> [event\_pattern\_json](#input\_event\_pattern\_json) | Event pattern as JSON text, for nested patterns (detail, prefix, wildcard, $or). Use this or event\_pattern. | `string` | `null` | no |
| <a name="input_input_transformer"></a> [input\_transformer](#input\_input\_transformer) | Rewrites the event before it reaches the target. Without it the raw event is sent. | <pre>object({<br/>    input_paths    = optional(map(string))<br/>    input_template = string<br/>  })</pre> | `null` | no |
| <a name="input_name_descriptor"></a> [name\_descriptor](#input\_name\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_target"></a> [target](#input\_target) | Single target with its retry policy and dead-letter queue. | `object({ id = string, arn = string, max_age = number, max_retries = number, dlq_arn = string })` | n/a | yes |
| <a name="input_target_role_arn"></a> [target\_role\_arn](#input\_target\_role\_arn) | ARN of the role EventBridge assumes to invoke the target. Required with ecs\_target. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the rule was configured with (read by the unit tests of the components). |
| <a name="output_rule_arn"></a> [rule\_arn](#output\_rule\_arn) | Rule ARN, computed from the names so policies never form a cycle. |
| <a name="output_rule_name"></a> [rule\_name](#output\_rule\_name) | Rule name. |
<!-- END_TF_DOCS -->
