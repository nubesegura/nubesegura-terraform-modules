# ecs-task

One Fargate task definition with one container, its log group, its execution role and its task role. The container is not privileged and its root filesystem is read-only; `writable_volumes` names the only writable paths. Both roles carry your permissions boundary, which must already exist in the account, and trust only ECS tasks of this account and Region. The execution role can log in to the registry, pull from `repository_arn` and write to the log group of the task. The task role has only your `statements`, and no policy without them.

## Example

```hcl
module "task" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/ecs-task?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"

  container_name = "add"
  image          = "000000000000.dkr.ecr.us-east-2.amazonaws.com/ecr-useast2-demo-ecs-add-dev:1.0.0"
  repository_arn = "arn:aws:ecr:us-east-2:000000000000:repository/ecr-useast2-demo-ecs-add-dev"
  cpu            = 256
  memory_mb      = 512
  container_port = 8443

  writable_volumes          = { tmp = "/tmp" }
  log_retention_days        = 14
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`; `container_name` is separate. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Rules

- A change of the definition (image, environment, size, roles, volumes) replaces the resource with a new revision. A plan check that stops replacements must accept this one.
- With `skip_destroy = true` (the default) old revisions stay active, so the service can go back to them. They also stay after a destroy: deregister them yourself if you need them gone.
- A new name (`context`, `region_code`, `env_type`, `descriptor`) replaces the log group (with its history), both roles and the task definition family.
- `environment` values are readable in the plan and the state: pass secret ARNs, never secret values, and grant the task role the permission to read them.
- Logs are sent with `awslogs` in non-blocking mode with a 25 MB buffer, so an unreachable log service does not stop the application. Lines can be lost when the buffer is full.
- The log group uses the service-managed encryption key and is deleted with the block.
- AWS accepts only some `cpu` and `memory_mb` pairs on Fargate; a wrong pair fails at apply.
- Role names have at most 64 characters.

## Inputs that weaken protection

- `statements` adds permissions to the task role; wildcard actions or resources widen it up to the permissions boundary.
- `skip_destroy = false` deregisters old revisions, so a service cannot go back to them.
- A low `log_retention_days` deletes logs sooner.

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
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_ecs_task_definition.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition) | resource |
| [aws_iam_role.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.task](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy.task](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_architecture"></a> [architecture](#input\_architecture) | Instruction set architecture of the task. | `string` | `"arm64"` | no |
| <a name="input_container_name"></a> [container\_name](#input\_container\_name) | Name of the container, also the log stream prefix; the service and the event targets refer to it. | `string` | n/a | yes |
| <a name="input_container_port"></a> [container\_port](#input\_container\_port) | TCP port that the container listens on; null for a task without a port. | `number` | `null` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_cpu"></a> [cpu](#input\_cpu) | Fargate CPU units of the task. | `number` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment variables of the container. They are readable in the plan and the state: pass secret ARNs, never secret values. | `map(string)` | `{}` | no |
| <a name="input_image"></a> [image](#input\_image) | Image with a tag or a sha256 digest; the tag latest is not accepted. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log group in days. | `number` | n/a | yes |
| <a name="input_memory_mb"></a> [memory\_mb](#input\_memory\_mb) | Fargate memory of the task in MiB; the accepted values depend on cpu. | `number` | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_repository_arn"></a> [repository\_arn](#input\_repository\_arn) | ARN of the ECR repository of the image; the execution role can pull from this repository only. | `string` | n/a | yes |
| <a name="input_skip_destroy"></a> [skip\_destroy](#input\_skip\_destroy) | Keep old revisions active when the definition changes or is destroyed, so that a service can go back to them. false deregisters them. | `bool` | `true` | no |
| <a name="input_statements"></a> [statements](#input\_statements) | Statements of the inline policy of the task role; without them the role has no policy. | `list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))` | `[]` | no |
| <a name="input_writable_volumes"></a> [writable\_volumes](#input\_writable\_volumes) | Ephemeral volumes, keyed by volume name, with the path where each is mounted: the only writable paths. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_container_name"></a> [container\_name](#output\_container\_name) | Name of the container. |
| <a name="output_execution_role_arn"></a> [execution\_role\_arn](#output\_execution\_role\_arn) | ARN of the execution role. |
| <a name="output_family"></a> [family](#output\_family) | Family of the task definition. |
| <a name="output_log_group_name"></a> [log\_group\_name](#output\_log\_group\_name) | Name of the log group of the task. |
| <a name="output_task_definition_arn"></a> [task\_definition\_arn](#output\_task\_definition\_arn) | ARN of the task definition, with its revision. |
| <a name="output_task_role_arn"></a> [task\_role\_arn](#output\_task\_role\_arn) | ARN of the task role. |
<!-- END_TF_DOCS -->
