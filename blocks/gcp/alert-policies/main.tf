locals {
  names = { for key in keys(var.alerts) : key => "alrm-${var.region_code}-${var.context}-${key}-${var.env_type}" }
}

resource "google_monitoring_alert_policy" "this" {
  for_each = var.alerts

  display_name          = local.names[each.key]
  combiner              = "OR"
  severity              = each.value.severity
  notification_channels = var.notification_channels
  user_labels           = var.user_labels

  documentation {
    content   = each.value.description
    mime_type = "text/markdown"
  }

  conditions {
    display_name = local.names[each.key]

    dynamic "condition_threshold" {
      for_each = each.value.metric == null ? [] : [each.value.metric]

      content {
        filter                  = condition_threshold.value.filter
        comparison              = condition_threshold.value.comparison
        threshold_value         = condition_threshold.value.threshold
        duration                = "${condition_threshold.value.duration_seconds}s"
        evaluation_missing_data = condition_threshold.value.missing_data

        aggregations {
          alignment_period     = "${condition_threshold.value.alignment_period_seconds}s"
          per_series_aligner   = condition_threshold.value.per_series_aligner
          cross_series_reducer = condition_threshold.value.cross_series_reducer
          group_by_fields      = condition_threshold.value.group_by_fields
        }
      }
    }

    dynamic "condition_prometheus_query_language" {
      for_each = each.value.promql == null ? [] : [each.value.promql]

      content {
        query                     = condition_prometheus_query_language.value.query
        duration                  = "${condition_prometheus_query_language.value.duration_seconds}s"
        evaluation_interval       = "${condition_prometheus_query_language.value.evaluation_interval_seconds}s"
        disable_metric_validation = condition_prometheus_query_language.value.allow_missing_metric
      }
    }

    dynamic "condition_matched_log" {
      for_each = each.value.log == null ? [] : [each.value.log]

      content {
        filter           = condition_matched_log.value.filter
        label_extractors = condition_matched_log.value.label_extractors
      }
    }
  }

  alert_strategy {
    auto_close = "604800s"

    # The API requires a rate limit for log alerts and refuses it for the others.
    dynamic "notification_rate_limit" {
      for_each = each.value.log == null ? [] : [each.value.log.notification_rate_seconds]

      content {
        period = "${notification_rate_limit.value}s"
      }
    }
  }
}
