# eks-cluster

A private EKS cluster with its role (permissions boundary), encrypted Kubernetes secrets and an encrypted control plane log group. The subnets, the two KMS keys and the permissions boundary policy must already exist. Nodes, add-ons and access entries are not part of this block (see [eks-node-group](../eks-node-group/)).

## Example

```hcl
module "eks_cluster" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/eks-cluster?ref=v1.1.0"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"
  kubernetes_version        = "1.33"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  secrets_kms_key_arn       = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000001"
  log_group_kms_key_arn     = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000002"
  log_retention_days        = 30
}
```

Names are built from `context`, `region_code`, `env_type` and the optional `descriptor`; the role name `iamr-<region_code>-<context>[-<descriptor>]-cluster-<env_type>` must have at most 64 characters. Tags come from your provider `default_tags`; the block adds `Name` to the cluster. A runnable configuration is in [examples/basic](examples/basic/).

## Fixed settings

Private endpoint only, authentication mode `API`, no administrator permissions for whoever creates the cluster (add access entries yourself), no self-managed add-ons, standard support, secrets encryption, the five control plane log types and IPv4. No input relaxes them. The role uses the secrets key by its exact ARN, and the key policy must allow it.

## Inputs that weaken protection

- `deletion_protection = false` (default `true`) lets the cluster be deleted.
- A short `log_retention_days` drops control plane logs, audit included, sooner.

## Arguments that replace the cluster

A change of `service_ipv4_cidr` or of a name part (`context`, `region_code`, `env_type`, `descriptor`) replaces the cluster. Do not change `secrets_kms_key_arn` on an existing cluster: AWS cannot swap the key of an enabled encryption, so read the plan for a replacement. With `deletion_protection` on, the deletion of a replacement fails.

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
| [aws_eks_cluster.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_cluster) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.secrets](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy_attachment.cluster](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Deletion protection of the cluster. false relaxes protection: the cluster can then be deleted. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Optional kebab-case descriptor that identifies the cluster inside the workload (naming segment). | `string` | `null` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Kubernetes version of the control plane, for example 1.33. | `string` | n/a | yes |
| <a name="input_log_group_kms_key_arn"></a> [log\_group\_kms\_key\_arn](#input\_log\_group\_kms\_key\_arn) | ARN of the customer managed key that encrypts the control plane log group; its policy must let CloudWatch Logs use it. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the control plane log group in days. | `number` | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_secrets_kms_key_arn"></a> [secrets\_kms\_key\_arn](#input\_secrets\_kms\_key\_arn) | ARN of the customer managed key that encrypts the Kubernetes secrets. | `string` | n/a | yes |
| <a name="input_service_ipv4_cidr"></a> [service\_ipv4\_cidr](#input\_service\_ipv4\_cidr) | Private range of the Kubernetes service addresses, /12 to /24; null lets EKS choose. A change replaces the cluster. | `string` | `null` | no |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Subnets of the control plane network interfaces, in at least two zones. | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_arn"></a> [cluster\_arn](#output\_cluster\_arn) | Cluster ARN. |
| <a name="output_cluster_certificate_authority"></a> [cluster\_certificate\_authority](#output\_cluster\_certificate\_authority) | Base64 certificate authority of the cluster. |
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | Endpoint of the Kubernetes API (private). |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Cluster name. |
| <a name="output_cluster_role_arn"></a> [cluster\_role\_arn](#output\_cluster\_role\_arn) | ARN of the cluster role. |
| <a name="output_cluster_role_name"></a> [cluster\_role\_name](#output\_cluster\_role\_name) | Name of the cluster role. |
| <a name="output_cluster_security_group_id"></a> [cluster\_security\_group\_id](#output\_cluster\_security\_group\_id) | Id of the security group that EKS creates for the cluster. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the cluster was configured with (read by the unit tests of the components). |
| <a name="output_kubernetes_version"></a> [kubernetes\_version](#output\_kubernetes\_version) | Kubernetes version of the control plane. |
| <a name="output_log_group_name"></a> [log\_group\_name](#output\_log\_group\_name) | Name of the control plane log group. |
<!-- END_TF_DOCS -->
