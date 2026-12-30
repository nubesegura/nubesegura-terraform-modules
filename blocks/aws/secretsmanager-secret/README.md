# secretsmanager-secret

A Secrets Manager secret encrypted with a customer managed KMS key, with a resource policy that denies requests without TLS and blocks public policies, an optional first value written through a write-only argument and an optional rotation by your function.

## Example

```hcl
ephemeral "aws_secretsmanager_random_password" "app" {
  password_length     = 32
  exclude_punctuation = true
}

module "secret" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/secretsmanager-secret?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"
  kms_key_arn = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"

  secret_value         = jsonencode({ username = "demo_app", password = ephemeral.aws_secretsmanager_random_password.app.random_password })
  secret_value_version = 1
}
```

The name is `sm-<region_code>-<context>-<descriptor>-<env_type>`. Tags come from your provider `default_tags`. A runnable configuration with rotation is in [examples/basic](examples/basic/).

## The value

`secret_value` is ephemeral and written through a write-only argument, so it is never in the plan or the state. There is no other way to pass a value, and no output returns it.

- Without `secret_value_version` the block does not manage a value.
- **Changing `secret_value_version` overwrites the live value, also after rotations.**
- **With `rotation`, set it back to null after the first apply** (see below).
- The block does not set `version_stages`, so it does not compete with the labels that rotation moves.

## With rotation: stop managing the value after the first apply

Secrets Manager removes versions without a staging label once a secret has more than 100 of them. After many rotations the first version disappears, and the next plan would create it again: the first value (with an ephemeral password, a new one) would become `AWSCURRENT` and overwrite the rotated password.

1. First apply with `secret_value_version = 1`.
2. Right after it, set `secret_value_version = null` and apply. Do it before many rotations have run.
3. That plan shows one delete, of the version resource. It deletes no version and does not change the live value: Secrets Manager has no call to delete a version, and the provider only removes staging labels, never `AWSCURRENT`.
   - If the first version still holds `AWSCURRENT`, the label stays and it remains the live value.
   - If it no longer does, its remaining labels (for example `AWSPREVIOUS`) are removed and `AWSCURRENT` stays on the rotated version.

A pipeline that stops on deletes needs an exception for this one. If the secret is created again (for example in a new environment), start from step 1.

## Rotation and the function permission

Secrets Manager needs a permission to invoke your function before the rotation is configured. The permission stays with the caller and uses the `secret_arn` output, which does not depend on the rotation:

```hcl
resource "aws_lambda_permission" "rotation" {
  statement_id  = "AllowSecretsManager"
  action        = "lambda:InvokeFunction"
  function_name = local.rotation_function_arn
  principal     = "secretsmanager.amazonaws.com"
  source_arn    = module.secret.secret_arn
}

resource "terraform_data" "rotation_function" {
  input      = local.rotation_function_arn
  depends_on = [aws_lambda_permission.rotation]
}

module "secret" {
  # ...
  rotation = {
    lambda_arn               = terraform_data.rotation_function.output
    automatically_after_days = 30
  }
}
```

The function role needs its own permissions on the secret and on the key. Do not use `depends_on` on the whole module: that is a cycle.

## Inputs that weaken protection

- `recovery_window_in_days = 0` deletes the secret at once, with no recovery. It must be applied before the destroy that uses it.
- `rotation = null` (the default) leaves the value unrotated.
- `rotation.rotate_immediately = true` rotates when the rotation is configured.
- `policy_statements` can grant access to more principals, including read access for another account; public grants are refused.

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
| [aws_secretsmanager_secret.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret) | resource |
| [aws_secretsmanager_secret_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_policy) | resource |
| [aws_secretsmanager_secret_rotation.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_rotation) | resource |
| [aws_secretsmanager_secret_version.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_version) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Description of the secret, never its value; null builds one from the descriptor. | `string` | `null` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key that encrypts the secret. | `string` | n/a | yes |
| <a name="input_policy_statements"></a> [policy\_statements](#input\_policy\_statements) | Statements added to the resource policy after the TLS-only deny. principals is keyed by type (AWS, Service). | <pre>list(object({<br/>    sid        = string<br/>    effect     = optional(string, "Allow")<br/>    principals = map(list(string))<br/>    actions    = list(string)<br/>    resources  = optional(list(string), ["*"])<br/>    condition  = optional(map(map(list(string))), {})<br/>  }))</pre> | `[]` | no |
| <a name="input_recovery_window_in_days"></a> [recovery\_window\_in\_days](#input\_recovery\_window\_in\_days) | Days a deleted secret can be recovered; 0 deletes it at once with no recovery (only for environments that are thrown away). | `number` | `30` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_rotation"></a> [rotation](#input\_rotation) | Rotation by a function of the caller; null for none. duration is the rotation window (for example 8h). The function permission is created by the caller before the rotation. | <pre>object({<br/>    lambda_arn               = string<br/>    automatically_after_days = optional(number)<br/>    schedule_expression      = optional(string)<br/>    duration                 = optional(string)<br/>    rotate_immediately       = optional(bool, false)<br/>  })</pre> | `null` | no |
| <a name="input_secret_value"></a> [secret\_value](#input\_secret\_value) | Value written to the secret through a write-only argument, never kept in the plan or the state. Written only when secret\_value\_version is set. | `string` | `null` | no |
| <a name="input_secret_value_version"></a> [secret\_value\_version](#input\_secret\_value\_version) | Version of secret\_value; null leaves the value unmanaged. Changing it overwrites the live value, also after rotations. | `number` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_secret_arn"></a> [secret\_arn](#output\_secret\_arn) | Secret ARN; it does not wait for the rotation, so the caller can build the function permission from it. |
| <a name="output_secret_name"></a> [secret\_name](#output\_secret\_name) | Secret name. |
<!-- END_TF_DOCS -->
