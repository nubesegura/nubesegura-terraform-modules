# security-group

A security group with one resource per inbound and outbound rule. With no rules it allows nothing in either direction.

## Example

```hcl
module "database" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/security-group?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "database"
  description = "Database: ingress from the service only"
  vpc_id      = "vpc-00000000000000000"

  ingress_rules = {
    service = {
      description                  = "Database port from the service"
      from_port                    = 5432
      to_port                      = 5432
      referenced_security_group_id = "sg-00000000000000000"
    }
  }
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`; the block adds only a `Name` tag, equal to the group name. A runnable configuration is in [examples/basic](examples/basic/).

## Rules

- The map key of a rule is its resource address: choose a stable one. Renaming a key recreates the rule.
- Each rule has exactly one peer: `cidr_ipv4`, `cidr_ipv6`, `prefix_list_id` or `referenced_security_group_id`.
- Ports are required, except with `ip_protocol = "-1"`, which takes none.
- Two groups can name each other in the same configuration: rules are separate resources and the `security_group_id` output does not wait for them, so there is no cycle (see [the example](examples/basic/main.tf)). A rule owned by another state can also be added with a plain `aws_vpc_security_group_*_rule` resource on that output.
- Rules added by hand outside Terraform are not detected.

## Inputs that weaken protection

- A rule with `cidr_ipv4 = "0.0.0.0/0"` or `cidr_ipv6 = "::/0"` opens the group to the internet (ingress) or lets it reach any address (egress). Nothing is open unless you write it.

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
| [aws_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_vpc_security_group_egress_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Description of the group; changing it replaces the group. | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the group inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_egress_rules"></a> [egress\_rules](#input\_egress\_rules) | Outbound rules by a key chosen by the caller; with none the group has no egress. | <pre>map(object({<br/>    description                  = string<br/>    ip_protocol                  = optional(string, "tcp")<br/>    from_port                    = optional(number)<br/>    to_port                      = optional(number)<br/>    cidr_ipv4                    = optional(string)<br/>    cidr_ipv6                    = optional(string)<br/>    prefix_list_id               = optional(string)<br/>    referenced_security_group_id = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_ingress_rules"></a> [ingress\_rules](#input\_ingress\_rules) | Inbound rules by a key chosen by the caller; a CIDR such as 0.0.0.0/0 opens the group to it. | <pre>map(object({<br/>    description                  = string<br/>    ip_protocol                  = optional(string, "tcp")<br/>    from_port                    = optional(number)<br/>    to_port                      = optional(number)<br/>    cidr_ipv4                    = optional(string)<br/>    cidr_ipv6                    = optional(string)<br/>    prefix_list_id               = optional(string)<br/>    referenced_security_group_id = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | Id of the VPC of the group. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_egress_rule_ids"></a> [egress\_rule\_ids](#output\_egress\_rule\_ids) | Outbound rule ids by key. |
| <a name="output_ingress_rule_ids"></a> [ingress\_rule\_ids](#output\_ingress\_rule\_ids) | Inbound rule ids by key. |
| <a name="output_security_group_id"></a> [security\_group\_id](#output\_security\_group\_id) | Group id. |
| <a name="output_security_group_name"></a> [security\_group\_name](#output\_security\_group\_name) | Group name. |
<!-- END_TF_DOCS -->
