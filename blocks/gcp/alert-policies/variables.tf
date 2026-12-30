variable "context" {
  type        = string
  description = "Functional context shared by every resource of the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,15}$", var.context))
    error_message = "context must be 2 to 16 lowercase letters or digits and start with a letter."
  }
}

variable "region_code" {
  type        = string
  description = "Region code without dashes (naming segment)."

  validation {
    condition     = can(regex("^[a-z]{2}[a-z0-9]{4,24}$", var.region_code))
    error_message = "region_code must be a region name without dashes, for example uscentral1."
  }
}

variable "env_type" {
  type        = string
  description = "Environment type, always the last segment of every name."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,15}$", var.env_type))
    error_message = "env_type must be 2 to 16 lowercase letters or digits and start with a letter."
  }
}

variable "notification_channels" {
  type        = list(string)
  description = "Channels that receive every alert, projects/<project>/notificationChannels/<id>."
  nullable    = false

  validation {
    condition     = length(var.notification_channels) > 0 && alltrue([for c in var.notification_channels : can(regex("^projects/[^/]+/notificationChannels/[^/]+$", c))])
    error_message = "notification_channels needs at least one projects/<project>/notificationChannels/<id>."
  }
}

variable "alerts" {
  type = map(object({
    description = string
    severity    = optional(string, "ERROR")
    metric = optional(object({
      filter                   = string
      comparison               = string
      threshold                = number
      duration_seconds         = optional(number, 0)
      alignment_period_seconds = optional(number, 60)
      per_series_aligner       = string
      cross_series_reducer     = optional(string)
      group_by_fields          = optional(list(string), [])
      missing_data             = optional(string)
    }))
    promql = optional(object({
      query                       = string
      duration_seconds            = optional(number, 0)
      evaluation_interval_seconds = optional(number, 60)
      allow_missing_metric        = optional(bool, false)
    }))
    log = optional(object({
      filter                    = string
      label_extractors          = optional(map(string), {})
      notification_rate_seconds = optional(number, 300)
    }))
  }))
  description = "Alerts by descriptor (a naming segment that must stay stable). description is the text of the notification: what happened and what to do. Each alert has exactly one of metric, promql and log."
  nullable    = false

  validation {
    condition     = length(var.alerts) > 0 && alltrue([for k in keys(var.alerts) : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", k))])
    error_message = "alerts needs at least one alert, each with a lowercase kebab-case key."
  }

  validation {
    condition     = alltrue([for a in var.alerts : length([for c in [a.metric != null, a.promql != null, a.log != null] : c if c]) == 1])
    error_message = "Each alert needs exactly one of metric, promql and log."
  }

  validation {
    condition     = alltrue([for a in var.alerts : length(trimspace(a.description)) > 0 && contains(["CRITICAL", "ERROR", "WARNING"], a.severity)])
    error_message = "Each alert needs a description and a severity of CRITICAL, ERROR or WARNING."
  }

  validation {
    condition = alltrue([for m in [for a in var.alerts : a.metric if a.metric != null] :
      contains(["COMPARISON_GT", "COMPARISON_LT"], m.comparison) && strcontains(m.filter, "metric.type") &&
      m.duration_seconds >= 0 && m.duration_seconds % 60 == 0 && m.alignment_period_seconds >= 60 && m.alignment_period_seconds % 60 == 0
    ])
    error_message = "metric needs a filter with metric.type, COMPARISON_GT or COMPARISON_LT, and times in multiples of 60 seconds."
  }

  validation {
    condition = alltrue([for m in [for a in var.alerts : a.metric if a.metric != null] :
      m.missing_data == null ? true : contains(["EVALUATION_MISSING_DATA_INACTIVE", "EVALUATION_MISSING_DATA_ACTIVE", "EVALUATION_MISSING_DATA_NO_OP"], m.missing_data)
    ])
    error_message = "missing_data must be null or one of the three EVALUATION_MISSING_DATA values."
  }

  validation {
    condition     = alltrue([for p in [for a in var.alerts : a.promql if a.promql != null] : p.duration_seconds >= 0 && p.evaluation_interval_seconds >= 30 && p.evaluation_interval_seconds % 30 == 0])
    error_message = "promql needs a duration of 0 or more and an evaluation interval in multiples of 30 seconds."
  }

  validation {
    condition     = alltrue([for l in [for a in var.alerts : a.log if a.log != null] : l.notification_rate_seconds >= 300])
    error_message = "notification_rate_seconds must be 300 or more."
  }
}

variable "user_labels" {
  type        = map(string)
  description = "Labels of the policies. The provider does not apply default_labels to alert policies, so pass the same map here."
  default     = {}
  nullable    = false
}
