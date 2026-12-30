# cloudwatch-alarm

A set of CloudWatch alarms, one per map entry, on a plain metric or on metric math, that notify SNS topics. Actions are always enabled.

## Example

```hcl
module "cloudwatch_alarm" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/cloudwatch-alarm?ref=v1.0.0"

  context           = "demo"
  region_code       = "useast2"
  env_type          = "dev"
  alarm_action_arns = ["arn:aws:sns:us-east-2:000000000000:sns-useast2-demo-alarms-dev"]

  alarms = {
    queue_age = {
      descriptor          = "queue-age"
      description         = "The oldest message is at least 10 minutes old."
      comparison_operator = "GreaterThanOrEqualToThreshold"
      threshold           = 600
      evaluation_periods  = 1
      treat_missing_data  = "notBreaching"
      metric = {
        namespace   = "AWS/SQS"
        metric_name = "ApproximateAgeOfOldestMessage"
        statistic   = "Maximum"
        period      = 300
        dimensions  = { QueueName = "sqs-useast2-demo-jobs-dev" }
      }
    }
  }
}
```

Names are `alrm-<region_code>-<context>-<descriptor>-<env_type>`. The map key is only the Terraform address: keep it stable. Changing a `descriptor` replaces the alarm. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

Only static thresholds on the statistics `Average`, `Sum`, `Minimum`, `Maximum` and `SampleCount`: no anomaly detection, percentiles or Metrics Insights queries. The topic policy and, on an encrypted topic, the key policy must let CloudWatch alarms publish.

## Inputs that weaken protection

- `treat_missing_data` other than `breaching` keeps an alarm quiet when the metric stops arriving.
- An empty `ok_action_arns` (the default) sends no recovery notice.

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
| [aws_cloudwatch_metric_alarm.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alarm_action_arns"></a> [alarm\_action\_arns](#input\_alarm\_action\_arns) | ARNs of the SNS topics notified when an alarm goes to ALARM. | `list(string)` | n/a | yes |
| <a name="input_alarms"></a> [alarms](#input\_alarms) | Alarms to create. The key is the Terraform address and must stay stable; descriptor is the naming segment. Each alarm has exactly one of metric and metric\_queries. | <pre>map(object({<br/>    descriptor          = string<br/>    description         = string<br/>    comparison_operator = string<br/>    threshold           = number<br/>    evaluation_periods  = number<br/>    datapoints_to_alarm = optional(number)<br/>    treat_missing_data  = string<br/>    metric = optional(object({<br/>      namespace   = string<br/>      metric_name = string<br/>      statistic   = string<br/>      period      = number<br/>      dimensions  = optional(map(string), {})<br/>    }))<br/>    metric_queries = optional(list(object({<br/>      id          = string<br/>      label       = optional(string)<br/>      return_data = optional(bool, false)<br/>      expression  = optional(string)<br/>      metric = optional(object({<br/>        namespace   = string<br/>        metric_name = string<br/>        statistic   = string<br/>        period      = number<br/>        dimensions  = optional(map(string), {})<br/>      }))<br/>    })))<br/>  }))</pre> | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_ok_action_arns"></a> [ok\_action\_arns](#input\_ok\_action\_arns) | ARNs of the SNS topics notified when an alarm returns to OK. | `list(string)` | `[]` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alarm_arns"></a> [alarm\_arns](#output\_alarm\_arns) | Alarm ARNs by map key. |
| <a name="output_alarm_names"></a> [alarm\_names](#output\_alarm\_names) | Alarm names by map key. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the alarms were configured with (read by the unit tests of the components). |
<!-- END_TF_DOCS -->
