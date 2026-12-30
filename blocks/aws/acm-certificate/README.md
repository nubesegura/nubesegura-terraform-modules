# acm-certificate

One public ACM certificate for one host name, or several with `subject_alternative_names`, validated by DNS, RSA 2048 and not exportable. The block creates no DNS record: publish `validation_record`, or every record of `validation_records`, in the zone of each name.

## Example

```hcl
module "acm_certificate" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/acm-certificate?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"
  domain_name = "api.demo.example.com"

  # Set false for the first request when the DNS record is published by someone else.
  wait_for_issuance = false
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Several host names

`subject_alternative_names` adds host names to the same certificate. `validation_records` holds one record per host name, keyed by it (the keys are known at plan time, so they can drive a `for_each`); `validation_record` stays the record of `domain_name`. ACM issues the certificate only when every record is published. Adding or removing a name replaces the certificate, with the new one created first. So adding a name to a certificate in use, with `wait_for_issuance = true`, keeps the apply waiting until the new record is published (up to `issuance_timeout_minutes`, 45 by default). ACM allows 10 names per certificate by default, `domain_name` included; the block does not check this quota.

## Another Region

Pass a provider of that Region and the matching `region_code`, for example `providers = { aws = aws.us_east_1 }` for a distribution. The block does not check `region_code` against the provider.

## First issuance

When the zone is managed elsewhere, apply with `wait_for_issuance = false`, publish the validation records, then apply with the default. ACM stops trying 72 hours after the request; such a certificate has to be replaced. Use `certificate_arn`, never `pending_certificate_arn`, to attach the certificate.

## Inputs that weaken protection

None.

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
| [aws_acm_certificate.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_acm_certificate_validation.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_domain_name"></a> [domain\_name](#input\_domain\_name) | Full host name of the certificate, lowercase, at most 64 characters, no wildcard. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_issuance_timeout_minutes"></a> [issuance\_timeout\_minutes](#input\_issuance\_timeout\_minutes) | Longest wait for the issuance, 1 to 120 minutes; used only while waiting. | `number` | `45` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_subject_alternative_names"></a> [subject\_alternative\_names](#input\_subject\_alternative\_names) | Additional host names of the same certificate, same rules as domain\_name. Changing them replaces the certificate. | `list(string)` | `[]` | no |
| <a name="input_wait_for_issuance"></a> [wait\_for\_issuance](#input\_wait\_for\_issuance) | Wait until ACM issues the certificate. false creates it and does not wait; certificate\_arn is then null. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_certificate_arn"></a> [certificate\_arn](#output\_certificate\_arn) | ARN of the issued certificate; null when the block does not wait. |
| <a name="output_domain_name"></a> [domain\_name](#output\_domain\_name) | Host name of the certificate. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the certificate was configured with (read by the unit tests of the components). |
| <a name="output_pending_certificate_arn"></a> [pending\_certificate\_arn](#output\_pending\_certificate\_arn) | ARN as soon as the certificate exists, possibly not issued: never for a listener, a domain or a distribution. |
| <a name="output_validation_record"></a> [validation\_record](#output\_validation\_record) | The DNS record that validates domain\_name. With additional names publish every record of validation\_records. |
| <a name="output_validation_records"></a> [validation\_records](#output\_validation\_records) | Every DNS validation record, keyed by host name (domain\_name and the additional names). |
<!-- END_TF_DOCS -->
