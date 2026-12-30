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

variable "descriptor" {
  type        = string
  description = "Kebab-case descriptor that identifies the resource inside the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }
}

variable "kms_key_id" {
  type        = string
  description = "Key id or ARN of the customer managed key that encrypts the queue. Required unless sqs_managed_encryption is true."
  default     = null

  validation {
    condition     = var.kms_key_id == null ? true : length(var.kms_key_id) > 0
    error_message = "kms_key_id must not be empty."
  }

  validation {
    condition     = (var.kms_key_id != null) != var.sqs_managed_encryption
    error_message = "set exactly one of kms_key_id and sqs_managed_encryption."
  }
}

variable "sqs_managed_encryption" {
  type        = bool
  description = "Relaxes the default: true encrypts the queue with the key managed by SQS, so there is no customer managed key, no key policy and no key usage record. Leave kms_key_id unset."
  default     = false
  nullable    = false
}

variable "visibility_timeout" {
  type        = number
  description = "Visibility timeout in seconds."
  default     = 30

  validation {
    condition     = var.visibility_timeout >= 0 && var.visibility_timeout <= 43200
    error_message = "visibility_timeout must be from 0 to 43200 seconds."
  }
}

variable "retention_seconds" {
  type        = number
  description = "Message retention in seconds."
  default     = 345600

  validation {
    condition     = var.retention_seconds >= 60 && var.retention_seconds <= 1209600
    error_message = "retention_seconds must be from 60 to 1209600."
  }
}

variable "redrive" {
  type        = object({ dlq_arn = string, max_receive_count = number })
  description = "Redrive to a dead-letter queue; null for none."
  default     = null

  validation {
    condition     = var.redrive == null ? true : (can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.redrive.dlq_arn)) && var.redrive.max_receive_count >= 1 && var.redrive.max_receive_count <= 1000)
    error_message = "redrive needs an SQS ARN and a max_receive_count from 1 to 1000."
  }
}

variable "allow_rules" {
  type        = list(object({ sid = string, rule_arn = string }))
  description = "Event rules allowed to send messages to the queue, one policy statement each."
  default     = []

  validation {
    condition     = alltrue([for r in var.allow_rules : can(regex("^[A-Za-z0-9]+$", r.sid)) && can(regex("^arn:aws[a-z-]*:events:[a-z0-9-]*:[0-9]{12}:rule/.+$", r.rule_arn))])
    error_message = "every allow_rules entry needs an alphanumeric sid and an event rule ARN."
  }
}

variable "alarm" {
  type = object({
    topic_arn           = string
    description         = string
    comparison_operator = optional(string, "GreaterThanThreshold")
    threshold           = optional(number, 0)
  })
  description = "Alarm on a not-empty queue (used for dead-letter queues); null for none. By default it fires when the visible messages are greater than 0."
  default     = null

  validation {
    condition     = var.alarm == null ? true : (can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]*:[0-9]{12}:.+$", var.alarm.topic_arn)) && length(var.alarm.description) > 0)
    error_message = "alarm needs an SNS topic ARN and a description."
  }

  validation {
    condition = var.alarm == null ? true : (
      (var.alarm.comparison_operator == "GreaterThanThreshold" && var.alarm.threshold >= 0) ||
      (var.alarm.comparison_operator == "GreaterThanOrEqualToThreshold" && var.alarm.threshold >= 1)
    )
    error_message = "alarm needs GreaterThanThreshold with a threshold from 0, or GreaterThanOrEqualToThreshold with a threshold from 1."
  }
}

variable "policy_id" {
  type        = string
  description = "Id of the queue policy; null writes no Id."
  default     = null

  validation {
    condition     = var.policy_id == null ? true : can(regex("^[A-Za-z0-9-]+$", var.policy_id))
    error_message = "policy_id must be null or letters, digits and hyphens."
  }
}

variable "allow_account_rules" {
  type        = bool
  description = "Allow every event rule of this account and Region to send messages (aws:SourceAccount and aws:SourceArn)."
  default     = false

  validation {
    condition     = !var.allow_account_rules || !contains([for r in var.allow_rules : r.sid], "AllowEventBridgeRules")
    error_message = "with allow_account_rules, no allow_rules entry may use the sid AllowEventBridgeRules."
  }
}

variable "allow_account_schedules" {
  type        = bool
  description = "Allow every EventBridge Scheduler schedule of this account and Region to send messages (aws:SourceAccount and aws:SourceArn)."
  default     = false

  validation {
    condition     = !var.allow_account_schedules || !contains([for r in var.allow_rules : r.sid], "AllowSchedulerSchedules")
    error_message = "with allow_account_schedules, no allow_rules entry may use the sid AllowSchedulerSchedules."
  }
}

variable "allow_bucket_arns" {
  type        = list(string)
  description = "Buckets of this account allowed to send their event notifications to the queue (aws:SourceArn and aws:SourceAccount)."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for a in var.allow_bucket_arns : can(regex("^arn:aws[a-z-]*:s3:::[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", a))])
    error_message = "allow_bucket_arns accepts only S3 bucket ARNs, without wildcards."
  }

  validation {
    condition     = length(var.allow_bucket_arns) == 0 || !contains([for r in var.allow_rules : r.sid], "AllowS3BucketNotifications")
    error_message = "with allow_bucket_arns, no allow_rules entry may use the sid AllowS3BucketNotifications."
  }
}

variable "receive_wait_seconds" {
  type        = number
  description = "Seconds a receive call waits for a message (long polling); 0 returns at once."
  default     = 0
  nullable    = false

  validation {
    condition     = var.receive_wait_seconds >= 0 && var.receive_wait_seconds <= 20 && floor(var.receive_wait_seconds) == var.receive_wait_seconds
    error_message = "receive_wait_seconds must be a whole number from 0 to 20."
  }
}
