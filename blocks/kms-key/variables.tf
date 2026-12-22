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

variable "deletion_window_days" {
  type        = number
  description = "Waiting period before a scheduled key deletion takes effect, 7 to 30 days."

  validation {
    condition     = var.deletion_window_days >= 7 && var.deletion_window_days <= 30 && floor(var.deletion_window_days) == var.deletion_window_days
    error_message = "deletion_window_days must be a whole number from 7 to 30."
  }
}

variable "via_services" {
  type        = list(string)
  description = "Short names of the services allowed through kms:ViaService, for example the queue, topic and table services."

  validation {
    condition     = alltrue([for s in var.via_services : can(regex("^[a-z0-9-]+$", s))])
    error_message = "via_services must hold short lowercase service names."
  }
}

variable "service_producers" {
  type        = list(string)
  description = "Service principals that produce encrypted data with the key (for example the events and alarms services)."

  validation {
    condition     = alltrue([for s in var.service_producers : can(regex("^[a-z0-9-]+[.]amazonaws[.]com$", s))])
    error_message = "service_producers must hold service principals."
  }
}

variable "description" {
  type        = string
  description = "Description of the key."

  validation {
    condition     = length(var.description) > 0 && length(var.description) <= 256
    error_message = "description must have 1 to 256 characters."
  }
}

variable "alias_descriptor" {
  type        = string
  description = "Kebab-case naming segment placed before the environment in the alias (and in the Name tag); null for none."
  default     = null

  validation {
    condition     = var.alias_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.alias_descriptor))
    error_message = "alias_descriptor must be null or lowercase kebab-case."
  }
}

variable "policy_id" {
  type        = string
  description = "Id of the key policy; null keeps MainKeyPolicy."
  default     = null

  validation {
    condition     = var.policy_id == null ? true : can(regex("^[A-Za-z0-9-]+$", var.policy_id))
    error_message = "policy_id must be null or letters, digits and hyphens."
  }
}

variable "restrict_to_caller_account" {
  type        = bool
  description = "Add the kms:CallerAccount condition (this account) to the usage and grant statements."
  default     = false
}

variable "grant_via_services" {
  type        = list(string)
  description = "Short names of the services through which grants may be created (kms:ViaService); null uses via_services."
  default     = null

  validation {
    condition     = var.grant_via_services == null ? true : (length(var.grant_via_services) > 0 && alltrue([for s in var.grant_via_services : can(regex("^[a-z0-9-]+$", s))]))
    error_message = "grant_via_services must be null or a non-empty list of short lowercase service names."
  }
}

variable "name_tag" {
  type        = bool
  description = "Set a Name tag on the key with the alias name without the alias/ prefix."
  default     = false
}

variable "allow_events_without_source_account" {
  type        = bool
  description = "Relaxes protection: moves events.amazonaws.com (it must be in service_producers) to its own statement WITHOUT the aws:SourceAccount condition, so the key no longer checks which account the EventBridge request comes from. Needed for EventBridge rules to publish to a topic encrypted with this key: AWS does not support aws:SourceAccount, aws:SourceArn or aws:SourceOrgID in the key policy for that delivery (https://docs.aws.amazon.com/sns/latest/dg/sns-key-management.html)."
  default     = false

  validation {
    condition     = !var.allow_events_without_source_account || anytrue([for s in var.service_producers : startswith(s, "events.")])
    error_message = "allow_events_without_source_account needs the events service principal in service_producers."
  }
}
