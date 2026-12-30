# vpc

A VPC with DNS support and hostnames, two public and two private subnets in two zones, an internet gateway, one public and one private route table, the public default route, an S3 gateway endpoint on the private table, a default security group with no rules and an optional Elastic IP for a NAT gateway.

## Example

```hcl
module "vpc" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/vpc?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  cidr_block  = "10.0.0.0/16"
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

Subnets are slices of `cidr_block`: with the defaults and a /16, the public ones are numbers 1 and 2 and the private ones 11 and 12 of the /24 range. Resources that have no name of their own get a `Name` tag, the only tag the block sets.

`public_subnet_tags` and `private_subnet_tags` add your own tags to the subnets of each type (for example the ones that load balancer controllers look for), next to `Name`. The key `Name` and the prefix `aws:` are refused.

## What the block does not do

- **It creates no VPC flow logs.** Add them yourself where you need them.
- It creates no NAT gateway and no private default route. Neither route table has inline routes, so routes created outside this state are not removed.
- The S3 endpoint keeps the default endpoint policy.

## Cost and operation

- `create_nat_eip = true` creates one Elastic IP, billed while it exists, associated or not.
- With `availability_zones = null` the first two zones (by name) of the Region are used. Set the input to pin them: a change of zone replaces the subnet.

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
| [aws_default_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_route.public_default](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route_table.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_vpc_endpoint.s3](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_endpoint) | resource |
| [aws_availability_zones.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_availability_zones"></a> [availability\_zones](#input\_availability\_zones) | The two zones of the subnets; null takes the first two zones of the Region. | `list(string)` | `null` | no |
| <a name="input_cidr_block"></a> [cidr\_block](#input\_cidr\_block) | IPv4 CIDR block of the VPC. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_create_nat_eip"></a> [create\_nat\_eip](#input\_create\_nat\_eip) | Create one Elastic IP for a NAT gateway; it is billed while it exists. | `bool` | `false` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case descriptor that identifies the network inside the workload (naming segment). | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_private_subnet_netnums"></a> [private\_subnet\_netnums](#input\_private\_subnet\_netnums) | Subnet numbers of the private subnets inside the VPC block, first zone first. | `list(number)` | <pre>[<br/>  11,<br/>  12<br/>]</pre> | no |
| <a name="input_private_subnet_tags"></a> [private\_subnet\_tags](#input\_private\_subnet\_tags) | Extra tags of the private subnets, added to Name. The key Name and the prefix aws: are refused. | `map(string)` | `{}` | no |
| <a name="input_public_subnet_netnums"></a> [public\_subnet\_netnums](#input\_public\_subnet\_netnums) | Subnet numbers of the public subnets inside the VPC block, first zone first. | `list(number)` | <pre>[<br/>  1,<br/>  2<br/>]</pre> | no |
| <a name="input_public_subnet_tags"></a> [public\_subnet\_tags](#input\_public\_subnet\_tags) | Extra tags of the public subnets, added to Name. The key Name and the prefix aws: are refused. | `map(string)` | `{}` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_subnet_newbits"></a> [subnet\_newbits](#input\_subnet\_newbits) | Bits added to the VPC prefix for every subnet (8 gives /24 subnets in a /16). | `number` | `8` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_internet_gateway_id"></a> [internet\_gateway\_id](#output\_internet\_gateway\_id) | Internet gateway id. |
| <a name="output_nat_eip_allocation_id"></a> [nat\_eip\_allocation\_id](#output\_nat\_eip\_allocation\_id) | Allocation id of the NAT Elastic IP; null without one. |
| <a name="output_nat_eip_public_ip"></a> [nat\_eip\_public\_ip](#output\_nat\_eip\_public\_ip) | Public address of the NAT Elastic IP; null without one. |
| <a name="output_private_route_table_id"></a> [private\_route\_table\_id](#output\_private\_route\_table\_id) | Private route table id. |
| <a name="output_private_subnet_ids"></a> [private\_subnet\_ids](#output\_private\_subnet\_ids) | Private subnet ids, first zone first. |
| <a name="output_public_route_table_id"></a> [public\_route\_table\_id](#output\_public\_route\_table\_id) | Public route table id. |
| <a name="output_public_subnet_ids"></a> [public\_subnet\_ids](#output\_public\_subnet\_ids) | Public subnet ids, first zone first. |
| <a name="output_s3_endpoint_id"></a> [s3\_endpoint\_id](#output\_s3\_endpoint\_id) | Id of the S3 gateway endpoint. |
| <a name="output_vpc_cidr_block"></a> [vpc\_cidr\_block](#output\_vpc\_cidr\_block) | CIDR block of the VPC. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | VPC id. |
<!-- END_TF_DOCS -->
