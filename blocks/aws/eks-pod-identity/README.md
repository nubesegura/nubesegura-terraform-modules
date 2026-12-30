# eks-pod-identity

One IAM role for a Kubernetes workload (permissions boundary and one inline policy) and its EKS Pod Identity association. The cluster, the namespace and the service account must already exist or be created elsewhere, the cluster needs the Pod Identity agent, and the permissions boundary policy must already exist in the account.

## Example

```hcl
module "eks_pod_identity" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/eks-pod-identity?ref=v1.0.0"

  context                   = "demo"
  region_code               = "useast2"
  env_type                  = "dev"
  descriptor                = "orders"
  cluster_name              = "eks-useast2-demo-dev"
  namespace                 = "orders"
  service_account           = "orders"
  permissions_boundary_name = "iamp-useast2-baseline-boundary-org"

  statements = [{
    sid       = "ReadTheApplicationSecret"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:us-east-2:000000000000:secret:sm-useast2-demo-orders-dev-AbCdEf"]
  }]
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`; the role name `iamr-<region_code>-<context>-<descriptor>-<env_type>` must have at most 64 characters. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Fixed trust

Only `pods.eks.amazonaws.com` may assume the role (`sts:AssumeRole` and `sts:TagSession`), and only when the session matches this account, `cluster_name`, `namespace` and `service_account` exactly. No input relaxes it. The association keeps the session tags and chains no other role, because the trust conditions read those tags.

Changing `cluster_name`, `namespace` or `service_account` changes the trust and the association together: pods of the old service account stop getting credentials. Running pods get the role only after they restart.

## Inputs that weaken protection

- `statements` is the whole permission set of the role. The actions `*` and `<service>:*` are refused; partial wildcards such as `s3:Get*` and wildcard `resources` are accepted and widen the role up to the permissions boundary.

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
| [aws_eks_pod_identity_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_pod_identity_association) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Exact name of the EKS cluster; the trust policy and the association use it. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Description of the role; null builds one from the descriptor and the environment. | `string` | `null` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_namespace"></a> [namespace](#input\_namespace) | Exact Kubernetes namespace of the service account. | `string` | n/a | yes |
| <a name="input_permissions_boundary_name"></a> [permissions\_boundary\_name](#input\_permissions\_boundary\_name) | Name of the permissions boundary policy that every role carries. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_service_account"></a> [service\_account](#input\_service\_account) | Exact name of the Kubernetes service account that assumes the role. | `string` | n/a | yes |
| <a name="input_statements"></a> [statements](#input\_statements) | Statements of the inline policy, the only permissions of the role. | `list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_association_arn"></a> [association\_arn](#output\_association\_arn) | ARN of the pod identity association. |
| <a name="output_association_id"></a> [association\_id](#output\_association\_id) | Id of the pod identity association. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the role and the association were configured with (read by the unit tests of the components). |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | Role ARN. |
| <a name="output_role_name"></a> [role\_name](#output\_role\_name) | Role name. |
<!-- END_TF_DOCS -->
