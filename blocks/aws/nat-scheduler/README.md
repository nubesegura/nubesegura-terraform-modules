# nat-scheduler

Two schedules that call your function to create (`on`) and remove (`off`) a NAT gateway, the role they assume, and the policy statements the function needs. The function itself is yours: build it with the `lambda-function` block and pass `function_statements` to its `statements` input. Those statements hold the NAT permissions only: give the function its dead-letter queue and key through the `dead_letter` input of `lambda-function`.

## Example

```hcl
module "nat_scheduler" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/nat-scheduler?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"

  function_arn = module.function.function_arn
  off_schedule = "cron(0 22 * * ? *)"
  on_schedule  = "cron(0 8 * * ? *)"
  time_zone    = "Etc/UTC"

  dead_letter_queue_arn     = "arn:aws:sqs:us-east-2:000000000000:sqs-useast2-demo-nat-dlq-dev"
  kms_key_arn               = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  public_subnet_id       = "subnet-00000000000000000"
  eip_allocation_id      = "eipalloc-00000000000000000"
  private_route_table_id = "rtb-00000000000000000"

  nat_gateway_tags = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

The schedules send `{"action":"on"}` or `{"action":"off"}` to the function. The function must tag the gateway with `Name = <nat_gateway_name output>` and the `nat_gateway_tags`: the statements allow creating only gateways with those tags, and deleting only those with the same `Name`, `env-type` and `repo-name`.

## The NAT gateway lives outside the state

The NAT gateway and the default route of the private table are created at run time by your function. Terraform does not know them. **Turn the NAT gateway off (invoke the function with `off` and wait until it is deleted) before a destroy**; otherwise the gateway keeps costing money and the subnet and the Elastic IP cannot be removed.

## Inputs that weaken protection

- `enabled = false` disables both schedules, so a gateway that is on stays on, with its cost.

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
| [aws_iam_role.schedules](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.schedules](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_scheduler_schedule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/scheduler_schedule) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_dead_letter_queue_arn"></a> [dead\_letter\_queue\_arn](#input\_dead\_letter\_queue\_arn) | ARN of the dead-letter queue of the schedules. | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case descriptor that identifies the NAT gateway inside the workload (naming segment). | `string` | `null` | no |
| <a name="input_eip_allocation_id"></a> [eip\_allocation\_id](#input\_eip\_allocation\_id) | Allocation id of the Elastic IP of the NAT gateway. | `string` | n/a | yes |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | Whether both schedules run; false leaves the NAT gateway as it is, with its cost. | `bool` | `true` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_function_arn"></a> [function\_arn](#input\_function\_arn) | ARN of the function that creates and deletes the NAT gateway; the schedules invoke it. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key of the dead-letter queue. | `string` | n/a | yes |
| <a name="input_nat_gateway_tags"></a> [nat\_gateway\_tags](#input\_nat\_gateway\_tags) | Tags that the function puts on the NAT gateway besides Name; the statements require them. | `map(string)` | n/a | yes |
| <a name="input_off_schedule"></a> [off\_schedule](#input\_off\_schedule) | Schedule expression that removes the NAT gateway. | `string` | n/a | yes |
| <a name="input_on_schedule"></a> [on\_schedule](#input\_on\_schedule) | Schedule expression that creates the NAT gateway. | `string` | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_private_route_table_id"></a> [private\_route\_table\_id](#input\_private\_route\_table\_id) | Route table whose default route the function manages. | `string` | n/a | yes |
| <a name="input_public_subnet_id"></a> [public\_subnet\_id](#input\_public\_subnet\_id) | Public subnet where the function creates the NAT gateway. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_time_zone"></a> [time\_zone](#input\_time\_zone) | IANA time zone of both schedules. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_function_statements"></a> [function\_statements](#output\_function\_statements) | Policy statements of the NAT function, in the shape of the statements input of lambda-function. |
| <a name="output_nat_gateway_name"></a> [nat\_gateway\_name](#output\_nat\_gateway\_name) | Name tag that the function must put on the NAT gateway. |
| <a name="output_schedule_arns"></a> [schedule\_arns](#output\_schedule\_arns) | Schedule ARNs by action (on, off). |
| <a name="output_schedule_names"></a> [schedule\_names](#output\_schedule\_names) | Schedule names by action (on, off). |
| <a name="output_schedule_role_arn"></a> [schedule\_role\_arn](#output\_schedule\_role\_arn) | ARN of the role that the schedules assume. |
<!-- END_TF_DOCS -->
