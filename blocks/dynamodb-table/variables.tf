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

variable "hash_key" {
  type        = string
  description = "Name of the partition key attribute."

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,254}$", var.hash_key))
    error_message = "hash_key must be a valid attribute name."
  }
}

variable "attributes" {
  type        = list(object({ name = string, type = string }))
  description = "Attribute definitions: the keys of the table and of its indexes."

  validation {
    condition     = length(var.attributes) > 0 && alltrue([for a in var.attributes : contains(["S", "N", "B"], a.type)])
    error_message = "attributes must not be empty and each type must be S, N or B."
  }

  validation {
    condition     = contains([for a in var.attributes : a.name], var.hash_key)
    error_message = "hash_key must be one of the attributes."
  }
}

variable "global_secondary_indexes" {
  type        = list(object({ name = string, hash_key = string, range_key = optional(string) }))
  description = "Global secondary indexes (all attributes projected)."
  default     = []

  validation {
    condition     = alltrue([for g in var.global_secondary_indexes : can(regex("^[A-Za-z0-9_.-]{3,255}$", g.name)) && contains([for a in var.attributes : a.name], g.hash_key)])
    error_message = "each index needs a valid name and a key declared in attributes."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the table."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be an ARN of the kms service."
  }
}

variable "point_in_time_recovery" {
  type        = bool
  description = "Continuous backups of the table."
}

variable "deletion_protection" {
  type        = bool
  description = "Deletion protection of the table."
}

variable "contributor_insights" {
  type        = bool
  description = "Contributor Insights on the table and its indexes."
}

variable "alarm_topic_arn" {
  type        = string
  description = "ARN of the topic notified by the throttle alarms. Required while throttle_alarms is true."
  default     = null

  validation {
    condition     = var.alarm_topic_arn == null ? true : can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]*:[0-9]{12}:.+$", var.alarm_topic_arn))
    error_message = "alarm_topic_arn must be an ARN of the sns service."
  }

  validation {
    condition     = var.throttle_alarms ? var.alarm_topic_arn != null : true
    error_message = "alarm_topic_arn is required when throttle_alarms is true."
  }
}

variable "throttle_alarms" {
  type        = bool
  description = "Throttle alarms of the table and its indexes. false creates none, so throttled requests raise no alarm from this block."
  default     = true
  nullable    = false
}

variable "range_key" {
  type        = string
  description = "Name of the sort key attribute, declared in attributes; null for none."
  default     = null

  validation {
    condition     = var.range_key == null ? true : contains([for a in var.attributes : a.name], var.range_key)
    error_message = "range_key must be one of the attributes."
  }

  validation {
    condition     = var.range_key == null ? true : var.range_key != var.hash_key
    error_message = "range_key must differ from hash_key."
  }
}

variable "stream_view_type" {
  type        = string
  description = "Content of the table stream (KEYS_ONLY, NEW_IMAGE, OLD_IMAGE or NEW_AND_OLD_IMAGES); null for no stream."
  default     = null

  validation {
    condition     = var.stream_view_type == null ? true : contains(["KEYS_ONLY", "NEW_IMAGE", "OLD_IMAGE", "NEW_AND_OLD_IMAGES"], var.stream_view_type)
    error_message = "stream_view_type must be null, KEYS_ONLY, NEW_IMAGE, OLD_IMAGE or NEW_AND_OLD_IMAGES."
  }
}

variable "ttl_attribute" {
  type        = string
  description = "Attribute that holds the expiry time of an item; null for no expiry."
  default     = null

  validation {
    condition     = var.ttl_attribute == null ? true : can(regex("^[A-Za-z][A-Za-z0-9_]{0,254}$", var.ttl_attribute))
    error_message = "ttl_attribute must be null or a valid attribute name."
  }
}
