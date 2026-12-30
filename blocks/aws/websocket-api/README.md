# websocket-api

An API Gateway WebSocket API with a Lambda authorizer on `$connect`, Lambda integrations, a stage with explicit deployments, throttling, encrypted access and execution log groups, invoke permissions and an optional regional custom domain.

## Example

```hcl
module "websocket_api" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/websocket-api?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "live"

  kms_key_arn        = "arn:aws:kms:us-east-2:000000000000:key/00000000-0000-0000-0000-000000000000"
  log_retention_days = 30
  throttling         = { rate_limit = 10, burst_limit = 20 }

  authorizer = {
    function_name = "fnc-useast2-demo-auth-dev"
    invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-auth-dev/invocations"
  }
  integrations = {
    handler = {
      function_name = "fnc-useast2-demo-handler-dev"
      invoke_arn    = "arn:aws:apigateway:us-east-2:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-2:000000000000:function:fnc-useast2-demo-handler-dev/invocations"
    }
  }
  routes = {
    "$connect"    = { integration = "handler" }
    "$disconnect" = { integration = "handler" }
    "$default"    = { integration = "handler", two_way = true }
  }
}
```

Names are built from `context`, `region_code`, `env_type` and `descriptor`. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Removing a route needs two deployments

The stage serves a snapshot, and the new one can be taken before the route is deleted. After removing a route, apply once, then give `redeploy_token` a new value and apply again. Adding or changing a route needs one apply.

## Custom domain

With a custom domain, set `disable_execute_api_endpoint = true` (recommended): the generated address stays open otherwise. Backends that call the connection management API must then use the domain.

A resource recreated by hand or with `-replace` does not change the deployment trigger: give `redeploy_token` a new value.

## Inputs that weaken protection

- `authorizer.identity_sources = []` calls the authorizer even without a credential; the function must refuse it.
- Routes other than `$connect` are not authorized again: they rely on the connection that `$connect` accepted.
- `access_log_format` can add addresses, headers or claims to the logs.

Execution logs need the API Gateway CloudWatch role of the account, which this block does not create. No DNS record is created.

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
| [aws_apigatewayv2_api.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_api) | resource |
| [aws_apigatewayv2_api_mapping.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_api_mapping) | resource |
| [aws_apigatewayv2_authorizer.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_authorizer) | resource |
| [aws_apigatewayv2_deployment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_deployment) | resource |
| [aws_apigatewayv2_domain_name.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_domain_name) | resource |
| [aws_apigatewayv2_integration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_integration) | resource |
| [aws_apigatewayv2_route.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_route) | resource |
| [aws_apigatewayv2_route_response.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_route_response) | resource |
| [aws_apigatewayv2_stage.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/apigatewayv2_stage) | resource |
| [aws_cloudwatch_log_group.access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_group.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_lambda_permission.authorizer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_permission) | resource |
| [aws_lambda_permission.integration](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_permission) | resource |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access_log_format"></a> [access\_log\_format](#input\_access\_log\_format) | Single line format of the access log. The default has no client address, header or query string; do not add credentials or message content. | `string` | `"{\"requestId\":\"$context.requestId\",\"requestTimeEpoch\":\"$context.requestTimeEpoch\",\"connectionId\":\"$context.connectionId\",\"eventType\":\"$context.eventType\",\"routeKey\":\"$context.routeKey\",\"status\":\"$context.status\",\"integrationLatency\":\"$context.integrationLatency\",\"authorizeStatus\":\"$context.authorize.status\"}"` | no |
| <a name="input_authorizer"></a> [authorizer](#input\_authorizer) | Lambda authorizer of $connect. An empty identity\_sources list relaxes it: the function is then called even when a request carries no credential and must refuse it itself. | <pre>object({<br/>    function_name    = string<br/>    invoke_arn       = string<br/>    identity_sources = optional(list(string), ["route.request.header.Authorization"])<br/>  })</pre> | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_custom_domain"></a> [custom\_domain](#input\_custom\_domain) | Regional custom domain mapped to the stage, with an issued certificate of the same Region; null for none. No DNS record is created. | `object({ domain_name = string, certificate_arn = string })` | `null` | no |
| <a name="input_description"></a> [description](#input\_description) | Description of the API; null for none. | `string` | `null` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the resource inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_disable_execute_api_endpoint"></a> [disable\_execute\_api\_endpoint](#input\_disable\_execute\_api\_endpoint) | Close the generated execute-api endpoint, so clients use only the custom domain; needs custom\_domain. stage\_url then stops working. | `bool` | `false` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_integrations"></a> [integrations](#input\_integrations) | Lambda functions behind the routes, keyed by a name of your choice. | `map(object({ function_name = string, invoke_arn = string }))` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn) | ARN of the customer managed key of the log group; its key policy must allow the CloudWatch Logs service for it. | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the log group in days. | `number` | n/a | yes |
| <a name="input_redeploy_token"></a> [redeploy\_token](#input\_redeploy\_token) | Any new value forces a new deployment; needed after removing a route. | `string` | `""` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_route_selection_expression"></a> [route\_selection\_expression](#input\_route\_selection\_expression) | Expression that picks the route of a message. | `string` | `"$request.body.action"` | no |
| <a name="input_route_throttling"></a> [route\_throttling](#input\_route\_throttling) | Throttling of single routes, keyed by route key. | `map(object({ rate_limit = number, burst_limit = number }))` | `{}` | no |
| <a name="input_routes"></a> [routes](#input\_routes) | Routes keyed by route key; $connect is required. two\_way sends the function result back to the client. Only $connect is authorized. | `map(object({ integration = string, two_way = optional(bool, false) }))` | n/a | yes |
| <a name="input_throttling"></a> [throttling](#input\_throttling) | Default throttling of every route of the stage. | `object({ rate_limit = number, burst_limit = number })` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_access_log_group_name"></a> [access\_log\_group\_name](#output\_access\_log\_group\_name) | Access log group. |
| <a name="output_api_id"></a> [api\_id](#output\_api\_id) | API id. |
| <a name="output_api_name"></a> [api\_name](#output\_api\_name) | API name. |
| <a name="output_domain_hosted_zone_id"></a> [domain\_hosted\_zone\_id](#output\_domain\_hosted\_zone\_id) | Hosted zone of that target; null without it. |
| <a name="output_domain_target_name"></a> [domain\_target\_name](#output\_domain\_target\_name) | Target of the DNS alias of the custom domain; null without it. |
| <a name="output_domain_url"></a> [domain\_url](#output\_domain\_url) | WebSocket URL of the custom domain; null without it. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the block was configured with (read by the unit tests of the components). |
| <a name="output_execution_arn"></a> [execution\_arn](#output\_execution\_arn) | ARN prefix of invoke permissions and connection management policies. |
| <a name="output_execution_log_group_name"></a> [execution\_log\_group\_name](#output\_execution\_log\_group\_name) | Execution log group. |
| <a name="output_stage_name"></a> [stage\_name](#output\_stage\_name) | Stage name. |
| <a name="output_stage_url"></a> [stage\_url](#output\_stage\_url) | WebSocket URL of the stage. |
<!-- END_TF_DOCS -->
