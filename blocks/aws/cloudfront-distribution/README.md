# cloudfront-distribution

A CloudFront distribution with S3 and Lambda function URL origins behind origin access control, and a security headers policy. It creates no bucket policy, function permission or DNS record: use `distribution_arn` and `distribution_domain_name` for them.

## Example

```hcl
module "cloudfront_distribution" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/cloudfront-distribution?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "web"

  aliases                 = ["www.demo.example.com"]
  certificate_arn         = "arn:aws:acm:us-east-1:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  content_security_policy = "default-src 'self'"
  default_origin          = "site"
  allow_missing_web_acl   = true

  origins = {
    site = { type = "s3", domain_name = "demo-site.s3.us-east-2.amazonaws.com", access_control_descriptor = "web" }
    api  = { type = "function_url", domain_name = "abc123.lambda-url.us-east-2.on.aws", access_control_descriptor = "api" }
  }
  routes = [{ path_pattern = "/api/*", origin = "api" }]
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

Viewers use TLS 1.2 (policy `TLSv1.2_2021`) or newer; S3 paths redirect HTTP to HTTPS and function paths accept HTTPS only. The policy sends HSTS (two years, subdomains, preload), `nosniff`, frame `DENY`, `strict-origin-when-cross-origin` and your `content_security_policy`.

`custom_response_headers` adds headers to that policy, on every behavior, for example `Permissions-Policy` or a fallback `Cache-Control` with `override = false` (the header of the origin wins). It does not accept the security headers above, and takes at most 10 headers. A fallback `Cache-Control` also reaches the function URL responses that send none and the single page application fallback, so keep its value conservative.

## Preparing a replacement distribution

CloudFront allows a host name on only one distribution at a time. While another distribution still holds yours, create this one with `aliases = []` and `allow_missing_aliases = true` (the certificate is still required), and test it through `distribution_domain_name`. Setting `aliases` later is an in-place update, not a replacement.

At the switch, move each name with `aws cloudfront update-domain-association`, run with credentials of the target account. The certificate here must cover the name. Between accounts, first create a TXT record that proves control of the name, with the domain name of this distribution as its value (`_www.example.com` for `www.example.com`, `_.example.com` for the apex). Point DNS here after the move.

> **Warning:** right after the move, and before any other apply of either configuration, add the names to `aliases` here and remove them from the old configuration (with `allow_missing_aliases = true` if it uses this block and none is left). Otherwise an apply here takes the name off this distribution, and an apply of the old configuration fails or tries to take it back.

The CloudFront Developer Guide lets the source distribution stay enabled for a move between accounts, but the API and CLI references say to disable it first. Check this before relying on a move without downtime. Removing the names from the old distribution and then adding them here also works, but requests fail in between.

## Off by default

Both settings below relax a team control while unset: CFD-05 (access logs, required in production) and CFD-13 (geographic restriction, required in every environment).

- **Access logs** (`access_log_destination_arn`): without them requests leave no record; turn them on in production. The bucket policy, and its key policy if it has one, must let the log delivery service write. Records hold client addresses and query strings. The block creates the three delivery resources in us-east-1.
- **Geographic restriction** (`blocked_countries`): set it where only some countries must be served.

## Origins

Grant each bucket `s3:GetObject` to the CloudFront service with `AWS:SourceArn` equal to `distribution_arn` (never add a `depends_on` between the two modules). A function URL origin needs `lambda:InvokeFunctionUrl` and `lambda:InvokeFunction` for CloudFront, limited to this distribution. For `POST` and `PUT` to a function URL behind origin access control the client must send the payload hash (`x-amz-content-sha256`).

## Not confirmed

The provider documentation does not describe the form of `access_log_destination_arn` with a prefix, nor the payload hash rule of function URL origins (it comes from the CloudFront guide). Check both on a first deployment.

## Inputs that weaken protection

- `allow_missing_web_acl = true` publishes the distribution without a web ACL.
- `allow_missing_aliases = true` accepts a distribution that serves no host name of yours.
- A loose `content_security_policy` weakens the protection of the page.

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
| [aws_cloudfront_distribution.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution) | resource |
| [aws_cloudfront_origin_access_control.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_access_control) | resource |
| [aws_cloudfront_response_headers_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy) | resource |
| [aws_cloudwatch_log_delivery.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery) | resource |
| [aws_cloudwatch_log_delivery_destination.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_destination) | resource |
| [aws_cloudwatch_log_delivery_source.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_source) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access_log_destination_arn"></a> [access\_log\_destination\_arn](#input\_access\_log\_destination\_arn) | ARN of an S3 bucket, with an optional prefix, that receives the access logs (standard logging v2); null for no logs. | `string` | `null` | no |
| <a name="input_aliases"></a> [aliases](#input\_aliases) | Host names of the distribution, covered by the certificate; empty only with allow\_missing\_aliases = true. | `list(string)` | n/a | yes |
| <a name="input_allow_missing_aliases"></a> [allow\_missing\_aliases](#input\_allow\_missing\_aliases) | Accept a distribution without host names, for example while another distribution still holds them. | `bool` | `false` | no |
| <a name="input_allow_missing_web_acl"></a> [allow\_missing\_web\_acl](#input\_allow\_missing\_web\_acl) | Accept a distribution without a web ACL. | `bool` | `false` | no |
| <a name="input_blocked_countries"></a> [blocked\_countries](#input\_blocked\_countries) | Two-letter country codes that the distribution refuses; empty for no restriction. | `list(string)` | `[]` | no |
| <a name="input_certificate_arn"></a> [certificate\_arn](#input\_certificate\_arn) | ARN of an issued ACM certificate of us-east-1. | `string` | n/a | yes |
| <a name="input_comment"></a> [comment](#input\_comment) | Comment of the distribution; null for none. | `string` | `null` | no |
| <a name="input_content_security_policy"></a> [content\_security\_policy](#input\_content\_security\_policy) | Value of the Content-Security-Policy header. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_custom_response_headers"></a> [custom\_response\_headers](#input\_custom\_response\_headers) | Response headers added to the policy, for example Permissions-Policy or a fallback Cache-Control. override = false keeps the header of the origin. | <pre>list(object({<br/>    header   = string<br/>    value    = string<br/>    override = optional(bool, false)<br/>  }))</pre> | `[]` | no |
| <a name="input_default_origin"></a> [default\_origin](#input\_default\_origin) | Key of the s3 origin that answers every path without a route. | `string` | n/a | yes |
| <a name="input_default_root_object"></a> [default\_root\_object](#input\_default\_root\_object) | Object served for the root path. | `string` | `"index.html"` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_headers_comment"></a> [headers\_comment](#input\_headers\_comment) | Comment of the response headers policy; null for none. | `string` | `null` | no |
| <a name="input_origins"></a> [origins](#input\_origins) | Origins keyed by origin id (keep the keys stable): type s3 (regional domain name of a bucket) or function\_url (host of a function URL). Each gets its own origin access control. | <pre>map(object({<br/>    type                       = string<br/>    domain_name                = string<br/>    access_control_descriptor  = string<br/>    access_control_description = optional(string)<br/>  }))</pre> | n/a | yes |
| <a name="input_price_class"></a> [price\_class](#input\_price\_class) | PriceClass\_100, PriceClass\_200 or PriceClass\_All. | `string` | `"PriceClass_100"` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_routes"></a> [routes](#input\_routes) | Path patterns sent to an origin, in order of precedence. | `list(object({ path_pattern = string, origin = string }))` | `[]` | no |
| <a name="input_spa_fallback"></a> [spa\_fallback](#input\_spa\_fallback) | Answer 403 and 404 with /index.html and status 200, for single page applications. | `bool` | `false` | no |
| <a name="input_web_acl_arn"></a> [web\_acl\_arn](#input\_web\_acl\_arn) | ARN of a WAFv2 web ACL of the global scope; required unless allow\_missing\_web\_acl is true. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_distribution_arn"></a> [distribution\_arn](#output\_distribution\_arn) | ARN of the distribution, for the policies of its origins. |
| <a name="output_distribution_domain_name"></a> [distribution\_domain\_name](#output\_distribution\_domain\_name) | Domain name of the distribution, the target of DNS aliases. |
| <a name="output_distribution_id"></a> [distribution\_id](#output\_distribution\_id) | Id of the distribution. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the distribution was configured with (read by the unit tests of the components). |
<!-- END_TF_DOCS -->
