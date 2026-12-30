mock_provider "google" {}

variables {
  context               = "demo"
  region_code           = "uscentral1"
  env_type              = "dev"
  notification_channels = ["projects/demo-project/notificationChannels/1"]
  alerts = {
    dead-letter = {
      description = "Messages wait in the dead-letter subscription."
      metric = {
        filter             = "resource.type = \"pubsub_subscription\" AND metric.type = \"pubsub.googleapis.com/subscription/num_undelivered_messages\""
        comparison         = "COMPARISON_GT"
        threshold          = 0
        per_series_aligner = "ALIGN_MAX"
      }
    }
    replicas = {
      description = "No available replica."
      severity    = "CRITICAL"
      promql      = { query = "kube_deployment_status_replicas_available < 1", duration_seconds = 300 }
    }
    account-key = {
      description = "A key was created."
      log         = { filter = "protoPayload.methodName = \"google.iam.admin.v1.CreateServiceAccountKey\"" }
    }
  }
}

run "one_policy_of_each_kind" {
  command = plan

  assert {
    condition     = google_monitoring_alert_policy.this["dead-letter"].display_name == "alrm-uscentral1-demo-dead-letter-dev" && alltrue([for p in google_monitoring_alert_policy.this : p.notification_channels == tolist(var.notification_channels) && p.enabled != false])
    error_message = "names by formula, every policy on and with the channels"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["dead-letter"].conditions[0].condition_threshold).comparison == "COMPARISON_GT" && one(google_monitoring_alert_policy.this["dead-letter"].conditions[0].condition_threshold).threshold_value == 0 && one(google_monitoring_alert_policy.this["dead-letter"].conditions[0].condition_threshold).duration == "0s" && one(google_monitoring_alert_policy.this["dead-letter"].conditions[0].condition_threshold).aggregations[0].alignment_period == "60s"
    error_message = "metric threshold"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["replicas"].conditions[0].condition_prometheus_query_language).duration == "300s" && one(google_monitoring_alert_policy.this["replicas"].conditions[0].condition_prometheus_query_language).disable_metric_validation == false && google_monitoring_alert_policy.this["replicas"].severity == "CRITICAL"
    error_message = "PromQL, with the metric checked by default"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["account-key"].conditions[0].condition_matched_log).filter == var.alerts["account-key"].log.filter && one(one(google_monitoring_alert_policy.this["account-key"].alert_strategy).notification_rate_limit).period == "300s"
    error_message = "log entry, with its rate limit"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["dead-letter"].conditions[0].condition_threshold).filter == var.alerts["dead-letter"].metric.filter && one(google_monitoring_alert_policy.this["replicas"].conditions[0].condition_prometheus_query_language).query == var.alerts["replicas"].promql.query && one(google_monitoring_alert_policy.this["replicas"].conditions[0].condition_prometheus_query_language).evaluation_interval == "60s"
    error_message = "filter and query of the caller"
  }
  assert {
    condition     = alltrue([for p in google_monitoring_alert_policy.this : one(p.alert_strategy).auto_close == "604800s"])
    error_message = "a silent incident closes after 7 days"
  }
  assert {
    condition     = alltrue([for k in ["dead-letter", "replicas"] : length(one(google_monitoring_alert_policy.this[k].alert_strategy).notification_rate_limit) == 0])
    error_message = "the rate limit is only for log alerts"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["replicas"].documentation).content == "No available replica."
    error_message = "the description is the text of the notification"
  }
}

run "relaxed_inputs_and_labels" {
  command = plan

  variables {
    user_labels = { env-type = "dev" }
    alerts = {
      quiet = {
        description = "Errors of the application."
        metric = {
          filter                   = "metric.type = \"logging.googleapis.com/user/errors\""
          comparison               = "COMPARISON_GT"
          threshold                = 5
          duration_seconds         = 60
          per_series_aligner       = "ALIGN_DELTA"
          missing_data             = "EVALUATION_MISSING_DATA_INACTIVE"
          alignment_period_seconds = 300
          cross_series_reducer     = "REDUCE_SUM"
          group_by_fields          = ["resource.label.namespace_name"]
        }
      }
      entry = {
        description = "Errors in the log."
        log = {
          filter                    = "severity >= ERROR"
          label_extractors          = { account = "EXTRACT(protoPayload.authenticationInfo.principalEmail)" }
          notification_rate_seconds = 600
        }
      }
      later = {
        description = "Metric of an application that is not running yet."
        promql      = { query = "demo_metric > 0", allow_missing_metric = true }
      }
    }
  }

  assert {
    condition     = one(google_monitoring_alert_policy.this["quiet"].conditions[0].condition_threshold).evaluation_missing_data == "EVALUATION_MISSING_DATA_INACTIVE" && one(google_monitoring_alert_policy.this["later"].conditions[0].condition_prometheus_query_language).disable_metric_validation
    error_message = "silence as healthy and unknown metric, only on request"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["quiet"].conditions[0].condition_threshold).aggregations[0].alignment_period == "300s" && one(google_monitoring_alert_policy.this["quiet"].conditions[0].condition_threshold).aggregations[0].per_series_aligner == "ALIGN_DELTA" && one(google_monitoring_alert_policy.this["quiet"].conditions[0].condition_threshold).aggregations[0].cross_series_reducer == "REDUCE_SUM" && one(google_monitoring_alert_policy.this["quiet"].conditions[0].condition_threshold).aggregations[0].group_by_fields == tolist(["resource.label.namespace_name"])
    error_message = "aggregation of the caller"
  }
  assert {
    condition     = one(google_monitoring_alert_policy.this["entry"].conditions[0].condition_matched_log).label_extractors == tomap(var.alerts["entry"].log.label_extractors) && one(one(google_monitoring_alert_policy.this["entry"].alert_strategy).notification_rate_limit).period == "600s"
    error_message = "labels taken from the log entry and slower notifications"
  }
  assert {
    condition     = google_monitoring_alert_policy.this["quiet"].user_labels == tomap({ env-type = "dev" })
    error_message = "labels of the caller"
  }
}

run "rejects_two_kinds" {
  command = plan

  variables {
    alerts = {
      both = {
        description = "Two kinds."
        promql      = { query = "up < 1" }
        log         = { filter = "severity >= ERROR" }
      }
    }
  }

  expect_failures = [var.alerts]
}

run "rejects_unsupported_comparison" {
  command = plan

  variables {
    alerts = {
      equal = {
        description = "Not accepted by the API."
        metric = {
          filter             = "metric.type = \"demo\""
          comparison         = "COMPARISON_EQ"
          threshold          = 1
          per_series_aligner = "ALIGN_MAX"
        }
      }
    }
  }

  expect_failures = [var.alerts]
}

run "rejects_no_channel" {
  command = plan

  variables {
    notification_channels = []
  }

  expect_failures = [var.notification_channels]
}
