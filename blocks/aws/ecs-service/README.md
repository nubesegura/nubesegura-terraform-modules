# ecs-service

One Fargate service that keeps your task definition running in private subnets, optionally behind a load balancer target group. A failed deployment is rolled back by the circuit breaker, and by default the apply waits for the result.

## Example

```hcl
module "service" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/ecs-service?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"

  cluster_arn         = "arn:aws:ecs:us-east-2:000000000000:cluster/ecsc-useast2-demo-app-dev"
  task_definition_arn = "arn:aws:ecs:us-east-2:000000000000:task-definition/ecst-useast2-demo-ecs-add-dev:1"
  desired_count       = 1
  subnet_ids          = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids  = ["sg-00000000000000000"]

  load_balancer = {
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:000000000000:targetgroup/tg-useast2-demo-ecs-add-dev/0000000000000000"
    container_name   = "add"
    container_port   = 8443
  }
}
```

The name is `ecss-<region_code>-<context>-<descriptor>-<env_type>`. Tags come from your provider `default_tags` and reach the tasks, together with the tags that ECS manages. A runnable configuration is in [examples/basic](examples/basic/). The cluster, task definition, target group and security groups come from the caller, for example from the `ecs-cluster`, `ecs-task`, `alb` and `security-group` blocks.

## Rules

- Fixed: Fargate capacity provider, no public address, circuit breaker with rollback, and deployments that keep 100 % of the tasks and allow 200 %.
- A change of `context`, `region_code`, `env_type`, `descriptor` (the name) or `cluster_arn` replaces the service: the old one is removed before the new one exists, so it is down in between.
- With a load balancer, the target group must already be attached to a listener when the service is created. `container_name` and `container_port` must match the task definition.
- The task roles must have their policies for as long as the service exists. If you create roles yourself, keep the service dependent on their policies, or a destroy can leave it draining.
- The block sets the number of tasks on every apply. It has no auto scaling.

## Deployments and failures

By default the apply waits until the deployment is stable, for up to 20 minutes, and fails if ECS rolls it back or gives up. The identity that applies needs `ecs:ListServiceDeployments` and `ecs:DescribeServiceDeployments` besides the usual service actions.

After a failed **update**, ECS runs the previous revision again, but your configuration still names the new one: the next plan proposes the failed revision again. Fix the cause, or set the previous revision, before the next apply.

After a failed **first creation** there is no previous revision to return to. The service stays in AWS, and Terraform marks it as tainted: the next plan **replaces** it (delete and create). A pipeline that refuses replacements stops there until someone decides:

- apply the replacement after fixing the cause, or
- after fixing the cause, run `terraform untaint` on the service (a change to the state) so that the next apply updates it in place.

Before the first apply, check that the image exists and that the subnets reach the registry, the log service and the secrets that the task reads.

A destroy removes the service; it does not remove the cluster, the task definition or the target group.

## Inputs that weaken protection

- `wait_for_steady_state = false`: the apply can succeed with a version that is rolled back afterwards. Check the result of the deployment yourself.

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
| [aws_ecs_service.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_arn"></a> [cluster\_arn](#input\_cluster\_arn) | ARN of the ECS cluster. Changing it replaces the service. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_desired_count"></a> [desired\_count](#input\_desired\_count) | Number of tasks to keep running. | `number` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_health_check_grace_period_seconds"></a> [health\_check\_grace\_period\_seconds](#input\_health\_check\_grace\_period\_seconds) | Seconds that a new task has before failed load balancer health checks count. Ignored without load\_balancer. | `number` | `60` | no |
| <a name="input_load_balancer"></a> [load\_balancer](#input\_load\_balancer) | Target group that the tasks register in, with the container and port that receive the traffic. null is a service without a load balancer. | <pre>object({<br/>    target_group_arn = string<br/>    container_name   = string<br/>    container_port   = number<br/>  })</pre> | `null` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Ids of the security groups of the tasks. | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Ids of the private subnets of the tasks. The tasks never get a public address. | `list(string)` | n/a | yes |
| <a name="input_task_definition_arn"></a> [task\_definition\_arn](#input\_task\_definition\_arn) | ARN of the task definition with its revision; a new revision starts a deployment. | `string` | n/a | yes |
| <a name="input_wait_for_steady_state"></a> [wait\_for\_steady\_state](#input\_wait\_for\_steady\_state) | true makes the apply wait until the deployment is stable and fail if it is rolled back. false ends the apply sooner and can succeed with a version that is rolled back afterwards. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_service_arn"></a> [service\_arn](#output\_service\_arn) | ARN of the service. |
| <a name="output_service_name"></a> [service\_name](#output\_service\_name) | Name of the service, for example for alarm dimensions. |
<!-- END_TF_DOCS -->
