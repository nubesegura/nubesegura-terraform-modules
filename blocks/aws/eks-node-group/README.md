# eks-node-group

A managed EKS node group with its role (permissions boundary) and launch template: metadata tokens required with hop limit 1 and an encrypted gp3 root disk. The cluster, the subnets, the security groups, the KMS key and the permissions boundary policy must already exist.

**Pass the security group of the cluster in `security_group_ids`**: with a launch template EKS does not add it, and without it the nodes cannot talk to the control plane.

## Example

```hcl
module "eks_node_group" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/eks-node-group?ref=v1.1.0"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  cluster_name              = "eksc-useast2-demo-dev"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  security_group_ids        = ["sg-00000000000000001", "sg-00000000000000002"]
  instance_types            = ["t4g.medium"]
  scaling                   = { min = 1, desired = 2, max = 3 }
  volume_kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"

  propagated_tags = {
    team-owner   = "demo-team"
    project-name = "demo"
    app-name     = "demo"
    repo-name    = "demo-repository"
    env-type     = "dev"
  }
}
```

Names are built from `context`, `region_code`, `env_type` and the optional `descriptor`; the role name `iamr-<region_code>-<context>[-<descriptor>]-node-<env_type>` must have at most 64 characters. A runnable configuration is in [examples/basic](examples/basic/).

## Tags

Your provider `default_tags` do not reach what a launch template creates. Pass them again in `propagated_tags` (instances, volumes and network interfaces); `instance_tags` adds tags to instances only and cannot repeat a key of `propagated_tags`. The block adds `Name` to instances and volumes.

## Version, keys and fixed settings

- `kubernetes_version = null` takes the version of the cluster when the group is created. Set it to upgrade the nodes and to detect drift. An upgrade replaces one node at a time.
- The key of the disk must let the Auto Scaling service-linked role use it (`allow_autoscaling_node_volumes` in [kms-key](../kms-key/)).
- No image, key pair or user data; Amazon Linux 2023 image types only, so the encrypted disk is the root disk.

## Arguments that replace the group

A change of `cluster_name`, `subnet_ids`, `instance_types`, `ami_type`, `capacity_type` or of a name part (`context`, `region_code`, `env_type`, `descriptor`) replaces the node group. Its name is fixed, so the old nodes are removed before the new ones start: plan an interruption.

## Inputs that weaken protection

- Every entry of `security_group_ids` widens what can reach the nodes.
- `capacity_type = "SPOT"` lets AWS take nodes back at short notice.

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
| [aws_eks_node_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_node_group) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.cni](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.registry](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.worker](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_launch_template.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_ami_type"></a> [ami\_type](#input\_ami\_type) | Amazon Linux 2023 node image type. Only types whose root device is /dev/xvda are accepted, so the encrypted disk is the root disk. | `string` | `"AL2023_ARM_64_STANDARD"` | no |
| <a name="input_capacity_type"></a> [capacity\_type](#input\_capacity\_type) | ON\_DEMAND or SPOT. | `string` | `"ON_DEMAND"` | no |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Exact name of the EKS cluster the nodes join. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case descriptor that identifies the node group inside the workload (naming segment). | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_instance_tags"></a> [instance\_tags](#input\_instance\_tags) | Extra tags of the instances only. Without Name and without the keys of propagated\_tags. | `map(string)` | `{}` | no |
| <a name="input_instance_types"></a> [instance\_types](#input\_instance\_types) | Instance types of the node group; their architecture must match ami\_type. | `list(string)` | n/a | yes |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Kubernetes version of the nodes; null takes the version of the cluster at creation. Set it to upgrade the nodes and to detect drift. | `string` | `null` | no |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_propagated_tags"></a> [propagated\_tags](#input\_propagated\_tags) | Tags of the instances, volumes and network interfaces, which default\_tags do not reach. Without Name. | `map(string)` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_scaling"></a> [scaling](#input\_scaling) | Number of nodes. | `object({ min = number, desired = number, max = number })` | n/a | yes |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Security groups of the nodes. With a launch template EKS does not add the cluster security group: pass it too. | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Subnets of the nodes. | `list(string)` | n/a | yes |
| <a name="input_taints"></a> [taints](#input\_taints) | Kubernetes taints of the nodes. | `list(object({ key = string, value = optional(string), effect = string }))` | `[]` | no |
| <a name="input_volume_kms_key_arn"></a> [volume\_kms\_key\_arn](#input\_volume\_kms\_key\_arn) | ARN of the customer managed key that encrypts the node disks; its policy must let the Auto Scaling service-linked role use it. | `string` | n/a | yes |
| <a name="input_volume_size_gb"></a> [volume\_size\_gb](#input\_volume\_size\_gb) | Size of the node disk in GiB, 20 to 100. | `number` | `20` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_autoscaling_group_name"></a> [autoscaling\_group\_name](#output\_autoscaling\_group\_name) | Name of the Auto Scaling group that EKS creates. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the node group was configured with (read by the unit tests of the components). |
| <a name="output_launch_template_id"></a> [launch\_template\_id](#output\_launch\_template\_id) | Id of the launch template. |
| <a name="output_node_group_arn"></a> [node\_group\_arn](#output\_node\_group\_arn) | Node group ARN. |
| <a name="output_node_group_name"></a> [node\_group\_name](#output\_node\_group\_name) | Node group name. |
| <a name="output_node_role_arn"></a> [node\_role\_arn](#output\_node\_role\_arn) | ARN of the node role. |
| <a name="output_node_role_name"></a> [node\_role\_name](#output\_node\_role\_name) | Name of the node role. |
<!-- END_TF_DOCS -->
