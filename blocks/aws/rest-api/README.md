# rest-api

A regional API Gateway REST API generated from a list of routes to Lambda functions, with a Cognito user pool authorizer, request validation, throttling, logs, a custom domain and alarms. CORS preflight (`OPTIONS`) methods have no authorizer and advertise `GET,POST,OPTIONS`. The functions need a `live` alias. The regional certificate ARN is read from an SSM parameter, DNS records are not created, and the account must already have the API Gateway CloudWatch Logs role.

## Example

```hcl
module "rest_api" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/rest-api?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"

  routes = {
    orders = {
      method        = "POST"
      path          = "orders"
      function_name = "fnc-useast2-demo-orders-dev"
      validate_body = true
      invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-orders-dev:live/invocations"
    }
  }

  base_paths           = ["/v1"]
  authorizer_name      = "users"
  cognito_user_pool_id = "us-east-2_EXAMPLE"
  validator_name       = "body"

  model = {
    name = "order"
    schema = jsonencode({
      type     = "object"
      required = ["id"]
      properties = {
        id = { type = "string" }
      }
    })
  }

  cors_allow_origin = "https://app.example.com"

  throttling = {
    rate_limit  = 50
    burst_limit = 100
  }

  tracing              = true
  log_retention_days   = 30
  domain_name          = "api.example.com"
  certificate_ssm_name = "/demo/dev/certificate-arn"
  alarm_topic_arn      = "arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- `web_acl_arn` empty (the default) attaches no web ACL to the stage.
- `cors_allow_origin = "*"` lets any web origin call the API from a browser.
- High `throttling` limits weaken protection against floods and runaway cost.
- `client_error_alarm = null` (the default) creates no alarm on 4XX responses.
- `validate_body = false` (the default of each route) skips request validation at the edge.
- `tracing = false` turns active tracing off; a low `log_retention_days` deletes logs sooner.

Access logs hold the caller source IP and subject claim; treat them as personal data. Log groups use the service-managed encryption key.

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
| [aws_api_gateway_base_path_mapping.root](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_base_path_mapping) | resource |
| [aws_api_gateway_deployment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_deployment) | resource |
| [aws_api_gateway_domain_name.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_domain_name) | resource |
| [aws_api_gateway_method_settings.all](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_method_settings) | resource |
| [aws_api_gateway_rest_api.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_rest_api) | resource |
| [aws_api_gateway_stage.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_stage) | resource |
| [aws_cloudwatch_log_group.access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_group.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_metric_alarm.api_4xx](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.api_5xx](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_lambda_permission.invoke](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_permission) | resource |
| [aws_ssm_parameter.published](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssm_parameter) | resource |
| [aws_wafv2_web_acl_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/wafv2_web_acl_association) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |
| [aws_ssm_parameter.certificate](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssm_parameter) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alarm_topic_arn"></a> [alarm\_topic\_arn](#input\_alarm\_topic\_arn) | ARN of the topic notified by the API alarms. | `string` | n/a | yes |
| <a name="input_authorizer_name"></a> [authorizer\_name](#input\_authorizer\_name) | Name of the user pool authorizer. | `string` | n/a | yes |
| <a name="input_base_paths"></a> [base\_paths](#input\_base\_paths) | Base paths under which every route is exposed. | `list(string)` | n/a | yes |
| <a name="input_certificate_ssm_name"></a> [certificate\_ssm\_name](#input\_certificate\_ssm\_name) | Name of the SSM parameter that holds the regional certificate ARN. | `string` | n/a | yes |
| <a name="input_client_error_alarm"></a> [client\_error\_alarm](#input\_client\_error\_alarm) | Alarm on 4XX responses; null for none. | `object({ threshold = number, period_seconds = number, description = string })` | `null` | no |
| <a name="input_cognito_user_pool_id"></a> [cognito\_user\_pool\_id](#input\_cognito\_user\_pool\_id) | Id of the user pool whose ID tokens the API accepts. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_cors_allow_origin"></a> [cors\_allow\_origin](#input\_cors\_allow\_origin) | Value of the allowed origin header. | `string` | n/a | yes |
| <a name="input_domain_name"></a> [domain\_name](#input\_domain\_name) | Custom domain name of the API. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log groups in days. | `number` | n/a | yes |
| <a name="input_model"></a> [model](#input\_model) | Request model: name and JSON schema text. | `object({ name = string, schema = string })` | n/a | yes |
| <a name="input_published_parameters"></a> [published\_parameters](#input\_published\_parameters) | SSM parameters published from the custom domain: name to description and attribute (dns\_name or hosted\_zone\_id). | `map(object({ description = string, attribute = string }))` | `{}` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_routes"></a> [routes](#input\_routes) | Routes by key; the block renders them under every base path. | `map(object({ method = string, path = string, invoke_arn = string, function_name = string, validate_body = optional(bool, false) }))` | n/a | yes |
| <a name="input_throttling"></a> [throttling](#input\_throttling) | Stage throttling. | `object({ rate_limit = number, burst_limit = number })` | n/a | yes |
| <a name="input_tracing"></a> [tracing](#input\_tracing) | Active tracing of the stage. | `bool` | n/a | yes |
| <a name="input_validator_name"></a> [validator\_name](#input\_validator\_name) | Name of the request validator. | `string` | n/a | yes |
| <a name="input_web_acl_arn"></a> [web\_acl\_arn](#input\_web\_acl\_arn) | Web ACL to associate with the stage; empty for none. | `string` | `""` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_api_base_url"></a> [api\_base\_url](#output\_api\_base\_url) | Base URL of the API through the custom domain (https://<domain>). |
| <a name="output_api_id"></a> [api\_id](#output\_api\_id) | REST API id. |
| <a name="output_api_regional_domain_name"></a> [api\_regional\_domain\_name](#output\_api\_regional\_domain\_name) | Regional domain name of the custom domain. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings that shape the API (read by the unit tests). |
| <a name="output_stage_name"></a> [stage\_name](#output\_stage\_name) | Name of the stage. |
<!-- END_TF_DOCS -->
