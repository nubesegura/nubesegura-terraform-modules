# ecr-repository

One private ECR repository with immutable tags, scan on push, encryption with your KMS key and a lifecycle policy that keeps the newest images. These cannot be turned off, and the block creates no repository policy. Repeat the block for each image.

## Example

```hcl
module "repository" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/ecr-repository?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "ecs-add"

  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Rules

- A new name (`context`, `region_code`, `env_type`, `descriptor`) or a new `kms_key_arn` replaces the repository, and the images in it are not copied.
- `kms_key_arn` must be the ARN of the key (`:key/`), not of an alias.
- A repository that holds images is not destroyed unless `force_delete` is true. Set it and apply before the destroy: the destroy reads the value stored in the state.
- A refused destroy has already removed the lifecycle policy: apply the configuration again.
- A rollback needs an image that the lifecycle policy has not expired. Choose `images_to_keep` with that in mind.

## Inputs that weaken protection

- `force_delete = true` lets a destroy remove the repository together with its images.
- A low `images_to_keep` deletes older images sooner.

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
| [aws_ecr_lifecycle_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_lifecycle_policy) | resource |
| [aws_ecr_repository.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_repository) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_force_delete"></a> [force\_delete](#input\_force\_delete) | Destroy the repository even when it holds images. For development only. | `bool` | `false` | no |
| <a name="input_images_to_keep"></a> [images\_to\_keep](#input\_images\_to\_keep) | Number of newest images that the lifecycle policy keeps; older ones expire. | `number` | `10` | no |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | Key ARN (not an alias) of the customer managed key that encrypts the images. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_repository_arn"></a> [repository\_arn](#output\_repository\_arn) | ARN of the repository. |
| <a name="output_repository_name"></a> [repository\_name](#output\_repository\_name) | Name of the repository. |
| <a name="output_repository_url"></a> [repository\_url](#output\_repository\_url) | URL of the repository, the image reference without the tag. |
<!-- END_TF_DOCS -->
