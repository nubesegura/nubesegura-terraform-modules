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

variable "description" {
  type        = string
  description = "Description of the secret, never its value; null builds one from the descriptor."
  default     = null
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the secret."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:(key|alias)/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be the ARN of a KMS key or alias."
  }
}

variable "secret_value" {
  type        = string
  description = "Value written to the secret through a write-only argument, never kept in the plan or the state. Written only when secret_value_version is set."
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "secret_value_version" {
  type        = number
  description = "Version of secret_value; null leaves the value unmanaged. Changing it overwrites the live value, also after rotations."
  default     = null

  validation {
    condition     = var.secret_value_version == null || var.secret_value != null
    error_message = "secret_value_version needs secret_value."
  }
}

variable "recovery_window_in_days" {
  type        = number
  description = "Days a deleted secret can be recovered; 0 deletes it at once with no recovery (only for environments that are thrown away)."
  default     = 30

  validation {
    condition     = var.recovery_window_in_days == 0 || (var.recovery_window_in_days >= 7 && var.recovery_window_in_days <= 30)
    error_message = "recovery_window_in_days must be 0 or from 7 to 30."
  }
}

variable "policy_statements" {
  type = list(object({
    sid        = string
    effect     = optional(string, "Allow")
    principals = map(list(string))
    actions    = list(string)
    resources  = optional(list(string), ["*"])
    condition  = optional(map(map(list(string))), {})
  }))
  description = "Statements added to the resource policy after the TLS-only deny. principals is keyed by type (AWS, Service)."
  default     = []

  validation {
    condition     = alltrue([for s in var.policy_statements : contains(["Allow", "Deny"], s.effect)])
    error_message = "effect must be Allow or Deny."
  }

  validation {
    condition     = alltrue([for s in var.policy_statements : s.effect != "Deny" || (length(s.condition) > 0 && alltrue([for pairs in values(s.condition) : length(pairs) > 0]))])
    error_message = "a Deny statement needs a condition, so that it can never lock every principal out."
  }
}

variable "rotation" {
  type = object({
    lambda_arn               = string
    automatically_after_days = optional(number)
    schedule_expression      = optional(string)
    duration                 = optional(string)
    rotate_immediately       = optional(bool, false)
  })
  description = "Rotation by a function of the caller; null for none. duration is the rotation window (for example 8h). The function permission is created by the caller before the rotation."
  default     = null

  validation {
    condition     = var.rotation == null ? true : (var.rotation.automatically_after_days == null) != (var.rotation.schedule_expression == null)
    error_message = "rotation needs exactly one of automatically_after_days or schedule_expression."
  }
}
