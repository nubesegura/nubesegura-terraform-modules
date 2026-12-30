# elasticache-redis

A Redis OSS replication group without cluster mode, with its subnet group, encrypted at rest and in transit, with automatic minor version upgrades.

## Example

```hcl
module "cache" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/elasticache-redis?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"

  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  engine_version   = "7.1"
  node_type        = "cache.t4g.micro"
  cache_node_count = 1
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/). The security groups come from the caller, for example from the `security-group` block.

## Rules

- There is no password and no user group: whoever reaches the port through the security groups can read and write. Allow only the groups of the clients. Clients must connect with TLS.
- `cache_node_count` has no default. With 1 node there is no copy and no failover. With 2 to 6, automatic failover and multi-zone are on; give subnets in two zones or more.
- Encryption at rest needs `kms_key_arn`, unless `use_service_managed_key = true`.
- `kms_key_arn` must be the ARN of the key (`:key/`), not of an alias.
- `engine_version` accepts only `7.1`: with an older minor, the plan after an automatic upgrade would read it as a downgrade and replace the cache.
- The replication group id has at most 40 characters.
- The block does not set up slow or engine log delivery.

## Inputs that weaken protection

- `use_service_managed_key = true`: you do not control the key of the data at rest.
- `snapshot_retention_days = 0`: no backups. Production should keep at least 1 day.
- `apply_immediately = true`: changes can restart the nodes at any time.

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
| [aws_elasticache_replication_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/elasticache_replication_group) | resource |
| [aws_elasticache_subnet_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/elasticache_subnet_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_apply_immediately"></a> [apply\_immediately](#input\_apply\_immediately) | true applies changes at once, with a possible restart, instead of in the maintenance window. | `bool` | `false` | no |
| <a name="input_cache_node_count"></a> [cache\_node\_count](#input\_cache\_node\_count) | Number of nodes: 1 has no copy; 2 to 6 add replicas with automatic failover across zones, at the cost of each node. | `number` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_engine_version"></a> [engine\_version](#input\_engine\_version) | Redis OSS version; only 7.1, the last Redis OSS 7 release of ElastiCache. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Key ARN (not an alias) of the customer managed key for encryption at rest; required unless use\_service\_managed\_key is true. | `string` | `null` | no |
| <a name="input_node_type"></a> [node\_type](#input\_node\_type) | Node type, for example cache.t4g.micro. | `string` | n/a | yes |
| <a name="input_port"></a> [port](#input\_port) | Port for client connections. | `number` | `6379` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Ids of the security groups of the cache. | `list(string)` | n/a | yes |
| <a name="input_snapshot_retention_days"></a> [snapshot\_retention\_days](#input\_snapshot\_retention\_days) | Days that automatic snapshots are kept; 0 turns backups off. | `number` | `1` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Ids of the private subnets of the subnet group; use two zones or more with more than one node. | `list(string)` | n/a | yes |
| <a name="input_use_service_managed_key"></a> [use\_service\_managed\_key](#input\_use\_service\_managed\_key) | true accepts encryption at rest with the key managed by the service instead of a customer managed key. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_port"></a> [port](#output\_port) | Port for client connections. |
| <a name="output_primary_endpoint_address"></a> [primary\_endpoint\_address](#output\_primary\_endpoint\_address) | DNS name of the primary endpoint; connect with TLS. |
| <a name="output_replication_group_arn"></a> [replication\_group\_arn](#output\_replication\_group\_arn) | ARN of the replication group. |
| <a name="output_replication_group_id"></a> [replication\_group\_id](#output\_replication\_group\_id) | Id of the replication group. |
<!-- END_TF_DOCS -->
