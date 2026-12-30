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
    condition     = can(regex("^[a-z]{2}[a-z0-9]{4,12}$", var.region_code))
    error_message = "region_code must be a Region name without dashes, for example the 6 to 14 characters of a Region."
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

variable "alarms" {
  type = map(object({
    descriptor          = string
    description         = string
    comparison_operator = string
    threshold           = number
    evaluation_periods  = number
    datapoints_to_alarm = optional(number)
    treat_missing_data  = string
    metric = optional(object({
      namespace   = string
      metric_name = string
      statistic   = string
      period      = number
      dimensions  = optional(map(string), {})
    }))
    metric_queries = optional(list(object({
      id          = string
      label       = optional(string)
      return_data = optional(bool, false)
      expression  = optional(string)
      metric = optional(object({
        namespace   = string
        metric_name = string
        statistic   = string
        period      = number
        dimensions  = optional(map(string), {})
      }))
    })))
  }))
  description = "Alarms to create. The key is the Terraform address and must stay stable; descriptor is the naming segment. Each alarm has exactly one of metric and metric_queries."
  nullable    = false

  validation {
    condition     = length(var.alarms) > 0
    error_message = "alarms must not be empty."
  }

  validation {
    condition     = alltrue([for a in var.alarms : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", a.descriptor))])
    error_message = "Each descriptor must be lowercase kebab-case."
  }

  validation {
    condition     = length(distinct([for a in var.alarms : a.descriptor])) == length(var.alarms)
    error_message = "Each descriptor must be unique in the map."
  }

  validation {
    condition     = alltrue([for a in var.alarms : length("alrm-${var.region_code}-${var.context}-${a.descriptor}-${var.env_type}") <= 255])
    error_message = "Each alarm name must have at most 255 characters."
  }

  validation {
    condition     = alltrue([for a in var.alarms : length(trimspace(a.description)) > 0])
    error_message = "Each description must not be empty."
  }

  validation {
    condition     = alltrue([for a in var.alarms : contains(["GreaterThanOrEqualToThreshold", "GreaterThanThreshold", "LessThanThreshold", "LessThanOrEqualToThreshold"], a.comparison_operator)])
    error_message = "comparison_operator must be one of the four static threshold operators."
  }

  validation {
    condition     = alltrue([for a in var.alarms : a.evaluation_periods >= 1 && floor(a.evaluation_periods) == a.evaluation_periods])
    error_message = "evaluation_periods must be a whole number of 1 or more."
  }

  validation {
    condition = alltrue([for a in var.alarms :
      a.datapoints_to_alarm == null ? true : a.datapoints_to_alarm >= 1 && a.datapoints_to_alarm <= a.evaluation_periods && floor(a.datapoints_to_alarm) == a.datapoints_to_alarm
    ])
    error_message = "datapoints_to_alarm must be a whole number from 1 to evaluation_periods."
  }

  validation {
    condition     = alltrue([for a in var.alarms : contains(["missing", "ignore", "breaching", "notBreaching"], a.treat_missing_data)])
    error_message = "treat_missing_data must be missing, ignore, breaching or notBreaching."
  }

  validation {
    condition     = alltrue([for a in var.alarms : (a.metric == null) != (a.metric_queries == null)])
    error_message = "Each alarm needs exactly one of metric and metric_queries."
  }

  validation {
    condition = alltrue([for a in var.alarms : a.metric_queries == null ? true : (
      length(a.metric_queries) <= 20 &&
      length([for q in a.metric_queries : q if q.return_data == true]) == 1 &&
      length(distinct([for q in a.metric_queries : q.id])) == length(a.metric_queries)
    )])
    error_message = "metric_queries takes up to 20 queries with unique ids and exactly one with return_data = true."
  }

  validation {
    condition = alltrue(flatten([for a in var.alarms : [for q in(a.metric_queries == null ? [] : a.metric_queries) :
      can(regex("^[a-z][a-zA-Z0-9_]{0,254}$", q.id)) && (q.expression == null) != (q.metric == null)
    ]]))
    error_message = "Each query needs an id that starts with a lowercase letter and exactly one of expression and metric."
  }

  validation {
    condition = alltrue([for m in concat(
      [for a in var.alarms : a.metric if a.metric != null],
      flatten([for a in var.alarms : [for q in(a.metric_queries == null ? [] : a.metric_queries) : q.metric if q.metric != null]]),
      ) :
      contains(["Average", "Sum", "Minimum", "Maximum", "SampleCount"], m.statistic) &&
      (contains([10, 20, 30], m.period) || (m.period >= 60 && m.period % 60 == 0))
    ])
    error_message = "statistic must be Average, Sum, Minimum, Maximum or SampleCount, and period 10, 20, 30 or a multiple of 60."
  }
}

variable "alarm_action_arns" {
  type        = list(string)
  description = "ARNs of the SNS topics notified when an alarm goes to ALARM."
  nullable    = false

  validation {
    condition     = length(var.alarm_action_arns) > 0 && alltrue([for a in var.alarm_action_arns : can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]*:[0-9]{12}:.+$", a))])
    error_message = "alarm_action_arns needs at least one ARN, all of the sns service."
  }
}

variable "ok_action_arns" {
  type        = list(string)
  description = "ARNs of the SNS topics notified when an alarm returns to OK."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for a in var.ok_action_arns : can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]*:[0-9]{12}:.+$", a))])
    error_message = "ok_action_arns must be ARNs of the sns service."
  }
}
