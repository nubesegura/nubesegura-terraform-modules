# alert-policies

A set of Cloud Monitoring alert policies that notify your channels. Each alert watches one thing: a metric threshold, a PromQL expression or a log entry.

## Example

```hcl
module "alerts" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/gcp/alert-policies?ref=v1.0.0"

  context               = "demo"
  region_code           = "uscentral1"
  env_type              = "dev"
  notification_channels = [var.notification_channel]
  user_labels           = var.labels

  alerts = {
    account-key = {
      description = "Someone created a service account key. Delete it if it was not planned."
      log = {
        filter = "protoPayload.methodName = \"google.iam.admin.v1.CreateServiceAccountKey\""
      }
    }
  }
}
```

The name is `alrm-<region_code>-<context>-<key of the map>-<env_type>`. One alert of each kind is in [examples/basic](examples/basic/).

## Before you use it

- **The provider does not put `default_labels` on alert policies.** Pass the same map in `user_labels`.
- The channel belongs to the caller; an e-mail address never goes through this block.
- `description` is sent in the notification: write what happened and what to do, without sensitive data.
- A log alert notifies at most once per `notification_rate_seconds` (300 by default). It only sees logs that the project keeps.
- An open incident without new data closes after 7 days.

## Inputs that weaken protection

- `promql.allow_missing_metric = true` accepts a metric that does not exist yet, for example before the application runs. A typing error in the metric name then goes unnoticed: the alert never fires.
- `metric.missing_data = "EVALUATION_MISSING_DATA_INACTIVE"` treats silence as healthy.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.16 |
| <a name="requirement_google"></a> [google](#requirement\_google) | >= 8.0.0, < 9.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | >= 8.0.0, < 9.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google_monitoring_alert_policy.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/monitoring_alert_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alerts"></a> [alerts](#input\_alerts) | Alerts by descriptor (a naming segment that must stay stable). description is the text of the notification: what happened and what to do. Each alert has exactly one of metric, promql and log. | <pre>map(object({<br/>    description = string<br/>    severity    = optional(string, "ERROR")<br/>    metric = optional(object({<br/>      filter                   = string<br/>      comparison               = string<br/>      threshold                = number<br/>      duration_seconds         = optional(number, 0)<br/>      alignment_period_seconds = optional(number, 60)<br/>      per_series_aligner       = string<br/>      cross_series_reducer     = optional(string)<br/>      group_by_fields          = optional(list(string), [])<br/>      missing_data             = optional(string)<br/>    }))<br/>    promql = optional(object({<br/>      query                       = string<br/>      duration_seconds            = optional(number, 0)<br/>      evaluation_interval_seconds = optional(number, 60)<br/>      allow_missing_metric        = optional(bool, false)<br/>    }))<br/>    log = optional(object({<br/>      filter                    = string<br/>      label_extractors          = optional(map(string), {})<br/>      notification_rate_seconds = optional(number, 300)<br/>    }))<br/>  }))</pre> | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_notification_channels"></a> [notification\_channels](#input\_notification\_channels) | Channels that receive every alert, projects/<project>/notificationChannels/<id>. | `list(string)` | n/a | yes |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_user_labels"></a> [user\_labels](#input\_user\_labels) | Labels of the policies. The provider does not apply default\_labels to alert policies, so pass the same map here. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_policy_ids"></a> [policy\_ids](#output\_policy\_ids) | Full resource name of each alert policy by descriptor. |
| <a name="output_policy_names"></a> [policy\_names](#output\_policy\_names) | Display name of each alert policy by descriptor. |
<!-- END_TF_DOCS -->
