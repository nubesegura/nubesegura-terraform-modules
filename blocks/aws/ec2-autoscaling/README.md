# ec2-autoscaling

A launch template and an Auto Scaling group with a launch lifecycle hook, an optional termination hook and target tracking policies.

**An apply creates a new template version but replaces no server.** The group keeps the version it was created with, and the block starts no instance refresh: the caller starts one with a desired configuration (`StartInstanceRefresh` with the outputs `launch_template_id` and `launch_template_latest_version`, for example from its pipeline). The reason is that the provider moves the group to the new version before it starts a refresh, so an automatic rollback returns to that same new version ([hashicorp/terraform-provider-aws issue 34189](https://github.com/hashicorp/terraform-provider-aws/issues/34189)). Started by the caller with a desired configuration, a rollback returns to the previous version.

## Example

```hcl
module "servers" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/ec2-autoscaling?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"

  image_id             = "ami-00000000000000000"
  instance_type        = "t4g.micro"
  instance_profile_arn = "arn:aws:iam::000000000000:instance-profile/demo"
  security_group_ids   = ["sg-00000000000000000"]
  subnet_ids           = ["subnet-00000000000000000", "subnet-11111111111111111"]
  min_size             = 1
  max_size             = 2
  propagated_tags      = { env-type = "dev" }
}
```

A runnable configuration is in [examples/basic](examples/basic/). The role, the instance profile, the user data, the image id, the security groups, the subnets and the target groups come from the caller.

## Rules

- Every server requires IMDSv2 with a hop limit of 1, has no key pair and no public address, and its root volume is encrypted and deleted with it. No input turns this off.
- The root volume type is `gp3`; no other type is accepted.
- With a customer managed `root_volume.kms_key_arn`, the key policy must allow the Auto Scaling service-linked role (`AWSServiceRoleForAutoScaling`) to use the key, or the servers fail to launch.
- User data holds no secrets: anyone who can read the template can read it.
- `propagated_tags` is required because the provider `default_tags` do not reach the group, servers, volumes or network interfaces. The block adds `Name` to the group, servers and volumes.
- `group_name`, `launch_hook_name` and `termination_hook_name` are built from the inputs, so a role and the user data can use them before the group exists. They give no ordering, and the servers need the role permissions that complete the launch hook from their first start. Do not put `depends_on` on the module: a policy that reads these outputs would then form a cycle. Put `depends_on = [aws_iam_role_policy.<name>]` on the `aws_iam_instance_profile` whose ARN goes to `instance_profile_arn`; the template and the group follow it.
- A server completes the launch hook (`CompleteLifecycleAction`) when it is ready. If it does not, `launch_hook.default_result` applies after `heartbeat_seconds`.
- The first creation waits up to `capacity_timeout` for `min_size` servers, and with target groups for them to be healthy there. If it fails, the group is tainted and the next apply replaces it.
- Later applies change neither the template version of the group nor its desired capacity.
- Changing `context`, `region_code`, `env_type` or `descriptor` replaces the template and the group.

## Inputs that weaken protection or add cost

- `instance_termination_protection = false` (default): the servers can be terminated through the EC2 API.
- `cpu_credits = "unlimited"`: CPU above the baseline is charged.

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
| [aws_autoscaling_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group) | resource |
| [aws_autoscaling_lifecycle_hook.launch](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_lifecycle_hook) | resource |
| [aws_autoscaling_lifecycle_hook.termination](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_lifecycle_hook) | resource |
| [aws_autoscaling_policy.target_tracking](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_policy) | resource |
| [aws_launch_template.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_capacity_timeout"></a> [capacity\_timeout](#input\_capacity\_timeout) | How long the first creation waits for the servers, for example 15m. | `string` | `"15m"` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_cpu_credits"></a> [cpu\_credits](#input\_cpu\_credits) | standard or unlimited (which can add charges); null for instance types without CPU credits. | `string` | `"standard"` | no |
| <a name="input_default_instance_warmup"></a> [default\_instance\_warmup](#input\_default\_instance\_warmup) | Seconds before a new server counts in the group metrics. | `number` | `120` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the group inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_health_check_grace_period"></a> [health\_check\_grace\_period](#input\_health\_check\_grace\_period) | Seconds in service before the health checks count; less than default\_instance\_warmup. | `number` | `60` | no |
| <a name="input_image_id"></a> [image\_id](#input\_image\_id) | Id of the image (ami-...). An SSM alias is refused: with it a rollback cannot return to the previous image. | `string` | n/a | yes |
| <a name="input_instance_profile_arn"></a> [instance\_profile\_arn](#input\_instance\_profile\_arn) | ARN of the IAM instance profile of the servers. | `string` | n/a | yes |
| <a name="input_instance_termination_protection"></a> [instance\_termination\_protection](#input\_instance\_termination\_protection) | true turns on API termination protection of the servers; the group can still terminate them. | `bool` | `false` | no |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | Instance type of the servers. | `string` | n/a | yes |
| <a name="input_launch_hook"></a> [launch\_hook](#input\_launch\_hook) | Hook that holds a new server until it completes the action or the time ends. | <pre>object({<br/>    heartbeat_seconds = optional(number, 600)<br/>    default_result    = optional(string, "CONTINUE")<br/>  })</pre> | `{}` | no |
| <a name="input_max_size"></a> [max\_size](#input\_max\_size) | Maximum number of servers; more than min\_size, so a replacement can launch before it terminates. | `number` | n/a | yes |
| <a name="input_min_size"></a> [min\_size](#input\_min\_size) | Minimum number of servers. | `number` | n/a | yes |
| <a name="input_propagated_tags"></a> [propagated\_tags](#input\_propagated\_tags) | Tags of the group, servers, volumes and network interfaces, which default\_tags do not reach. Without Name. | `map(string)` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_root_volume"></a> [root\_volume](#input\_root\_volume) | Root volume, always encrypted and deleted with its server. A null kms\_key\_arn uses the account default key for EBS. | <pre>object({<br/>    device_name = optional(string, "/dev/xvda")<br/>    size_gb     = optional(number, 8)<br/>    type        = optional(string, "gp3")<br/>    kms_key_arn = optional(string)<br/>  })</pre> | `{}` | no |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Ids of the security groups of the servers. | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Ids of the subnets of the servers, private ones, in at least two zones. | `list(string)` | n/a | yes |
| <a name="input_target_group_arns"></a> [target\_group\_arns](#input\_target\_group\_arns) | Target groups that the servers register in. With none the group uses the EC2 health check, else the ELB one. | `list(string)` | `[]` | no |
| <a name="input_target_tracking"></a> [target\_tracking](#input\_target\_tracking) | Target tracking policies by stable key, which is a naming segment. resource\_label goes only, and always, with ALBRequestCountPerTarget. | <pre>map(object({<br/>    target_value           = number<br/>    predefined_metric_type = string<br/>    resource_label         = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_termination_hook"></a> [termination\_hook](#input\_termination\_hook) | Hook that holds a server before it is terminated; null creates none. descriptor is a naming segment. | <pre>object({<br/>    descriptor        = optional(string, "drain")<br/>    heartbeat_seconds = number<br/>    default_result    = optional(string, "CONTINUE")<br/>  })</pre> | `null` | no |
| <a name="input_user_data_base64"></a> [user\_data\_base64](#input\_user\_data\_base64) | User data in base64, up to 16 KB decoded; null sets none. No secrets: it can be read from the template. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the group was configured with (read by the unit tests of the components). |
| <a name="output_group_arn"></a> [group\_arn](#output\_group\_arn) | ARN of the Auto Scaling group. |
| <a name="output_group_name"></a> [group\_name](#output\_group\_name) | Name of the Auto Scaling group, known before it exists. |
| <a name="output_launch_hook_name"></a> [launch\_hook\_name](#output\_launch\_hook\_name) | Name of the launch lifecycle hook, known before the group exists. |
| <a name="output_launch_template_id"></a> [launch\_template\_id](#output\_launch\_template\_id) | Id of the launch template. |
| <a name="output_launch_template_latest_version"></a> [launch\_template\_latest\_version](#output\_launch\_template\_latest\_version) | Latest version of the launch template: the desired configuration of a refresh. |
| <a name="output_termination_hook_name"></a> [termination\_hook\_name](#output\_termination\_hook\_name) | Name of the termination lifecycle hook; null without one. |
<!-- END_TF_DOCS -->
