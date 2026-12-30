# rds-postgres

A private PostgreSQL instance on gp3, encrypted with your key, with its subnet group, a parameter group that requires TLS, the engine log groups and a master password that RDS creates and rotates in Secrets Manager. There is no password input.

## Example

```hcl
module "database" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/rds-postgres?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"

  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  engine_major_version = "17"
  instance_class       = "db.t4g.micro"
  multi_az             = false
  db_name              = "app"
  master_username      = "appadmin"
  master_rotation_days = 7
  log_retention_days   = 14
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/). The security groups come from the caller, for example from the `security-group` block.

## Rules

- Applications must not use the master user. Give each one its own database user with the privileges it needs. IAM database authentication is off.
- `engine_major_version` is a major number. RDS upgrades the minor version in the maintenance window and the plan stays clean. A major upgrade is not supported: the parameter group keeps one name for every version.
- `multi_az` has no default. A standby in a second zone survives a zone failure and roughly doubles the instance cost; production normally needs it.
- A delete setting (`deletion_protection`, `skip_final_snapshot`, `final_snapshot_identifier`, `delete_automated_backups`) must be applied before the destroy that uses it: the destroy reads the value stored in the state, not the new one in your configuration.
- The final snapshot is named `<identifier>-final` unless you give `final_snapshot_identifier`. It stays after the destroy, so a second destroy of a database with the same name needs another final snapshot name.
- With `delete_automated_backups = false` (the default) the automated backups outlive the instance until their retention ends.
- The engine log groups use the encryption managed by CloudWatch Logs and are deleted with the block.
- `kms_key_arn` must be the ARN of the key (`:key/`), not of an alias: RDS returns the key ARN, so an alias would plan a replacement on every run.
- Changing `db_name`, `master_username` or `kms_key_arn` replaces the instance.
- Turning `export_engine_logs` off deletes the log groups with their history.
- A destroy that RDS refuses (for example because of deletion protection) has already cancelled the rotation of the master secret: apply the configuration again. Do not run a destroy to test the protection.
- The instance identifier has at most 63 characters.
- The block does not create an AWS Backup plan, RDS Proxy, read replicas, event subscriptions or Performance Insights.

## Inputs that weaken protection

- `deletion_protection = false`: the database can be deleted.
- `skip_final_snapshot = true`: a delete loses the data.
- `delete_automated_backups = true`: a delete removes the automated backups too.
- `backup_retention_days` below 15: a shorter recovery window.
- `apply_immediately = true`: changes can restart the database at any time.
- `export_engine_logs = false`: no engine logs in CloudWatch Logs.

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
| [aws_cloudwatch_log_group.engine](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_db_instance.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_instance) | resource |
| [aws_db_parameter_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_parameter_group) | resource |
| [aws_db_subnet_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_subnet_group) | resource |
| [aws_secretsmanager_secret_rotation.master](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_rotation) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_allocated_storage"></a> [allocated\_storage](#input\_allocated\_storage) | Allocated gp3 storage in GB. | `number` | `20` | no |
| <a name="input_apply_immediately"></a> [apply\_immediately](#input\_apply\_immediately) | true applies changes at once, with a possible restart, instead of in the maintenance window. | `bool` | `false` | no |
| <a name="input_backup_retention_days"></a> [backup\_retention\_days](#input\_backup\_retention\_days) | Days that automated backups are kept; a low value shortens the recovery window. | `number` | `15` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_db_name"></a> [db\_name](#input\_db\_name) | Name of the initial database. | `string` | n/a | yes |
| <a name="input_delete_automated_backups"></a> [delete\_automated\_backups](#input\_delete\_automated\_backups) | true removes the automated backups together with the instance. | `bool` | `false` | no |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Deletion protection; false lets the database be deleted. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_engine_major_version"></a> [engine\_major\_version](#input\_engine\_major\_version) | PostgreSQL major version, for example 17; RDS picks and upgrades the minor version. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_export_engine_logs"></a> [export\_engine\_logs](#input\_export\_engine\_logs) | false stops the export of the postgresql and upgrade logs to CloudWatch Logs. | `bool` | `true` | no |
| <a name="input_final_snapshot_identifier"></a> [final\_snapshot\_identifier](#input\_final\_snapshot\_identifier) | Name of the final snapshot; null builds it from the instance name. Ignored with skip\_final\_snapshot. | `string` | `null` | no |
| <a name="input_instance_class"></a> [instance\_class](#input\_instance\_class) | Instance class, for example db.t4g.micro. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Key ARN (not an alias) of the customer managed key that encrypts the storage and the master secret. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the engine log groups in days. | `number` | n/a | yes |
| <a name="input_master_rotation_days"></a> [master\_rotation\_days](#input\_master\_rotation\_days) | Days between rotations of the master secret, which RDS manages without a function. | `number` | n/a | yes |
| <a name="input_master_username"></a> [master\_username](#input\_master\_username) | Master user name; only for administration, migrations and rotation. | `string` | n/a | yes |
| <a name="input_multi_az"></a> [multi\_az](#input\_multi\_az) | Standby copy in a second zone: survives a zone failure and roughly doubles the instance cost. | `bool` | n/a | yes |
| <a name="input_port"></a> [port](#input\_port) | Port of the database. | `number` | `5432` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Ids of the security groups of the instance. | `list(string)` | n/a | yes |
| <a name="input_skip_final_snapshot"></a> [skip\_final\_snapshot](#input\_skip\_final\_snapshot) | true deletes the database without a final snapshot: the data is lost. | `bool` | `false` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Ids of the private subnets of the subnet group, in at least two zones. | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_address"></a> [address](#output\_address) | DNS name of the instance. |
| <a name="output_db_name"></a> [db\_name](#output\_db\_name) | Name of the initial database. |
| <a name="output_identifier"></a> [identifier](#output\_identifier) | Identifier of the instance. |
| <a name="output_master_secret_arn"></a> [master\_secret\_arn](#output\_master\_secret\_arn) | ARN of the master secret created by RDS. |
| <a name="output_master_secret_name"></a> [master\_secret\_name](#output\_master\_secret\_name) | Name of the master secret without the random suffix, to match it in event patterns. |
| <a name="output_port"></a> [port](#output\_port) | Port of the instance. |
<!-- END_TF_DOCS -->
