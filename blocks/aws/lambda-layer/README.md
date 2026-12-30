# lambda-layer

A Lambda layer version published from an object already stored in S3. Old versions are kept when the layer changes and when it is destroyed, unless `skip_destroy = false`.

## Example

```hcl
module "lambda_layer" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/lambda-layer?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "shared"
  description = "Shared libraries"

  artifact = {
    bucket     = "example-artifacts"
    key        = "layers/shared.zip"
    sha256_b64 = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  }

  runtimes      = ["python3.14"]
  architectures = ["arm64"]
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

`skip_destroy = false` deletes the previous version, so there is nothing to go back to.

Changing `skip_destroy` on an existing layer can publish a new version.

Kept versions are not tracked by Terraform after a change or destroy; delete them yourself when they are no longer used.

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
| [aws_lambda_layer_version.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_layer_version) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_architectures"></a> [architectures](#input\_architectures) | Compatible architectures. | `list(string)` | n/a | yes |
| <a name="input_artifact"></a> [artifact](#input\_artifact) | S3 object that holds the layer package and its SHA-256 (base64). | `object({ bucket = string, key = string, sha256_b64 = string })` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Layer description. | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_runtimes"></a> [runtimes](#input\_runtimes) | Compatible runtimes. | `list(string)` | n/a | yes |
| <a name="input_skip_destroy"></a> [skip\_destroy](#input\_skip\_destroy) | Keep old layer versions when the layer changes or is destroyed. false deletes them. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the layer was configured with (read by the unit tests of the components). |
| <a name="output_layer_name"></a> [layer\_name](#output\_layer\_name) | Layer name. |
| <a name="output_layer_version_arn"></a> [layer\_version\_arn](#output\_layer\_version\_arn) | ARN of the published layer version. |
<!-- END_TF_DOCS -->
