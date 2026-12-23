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

variable "archive_retention_days" {
  type        = number
  description = "Days the event archive keeps events; 0 keeps them without expiry."

  validation {
    condition     = var.archive_retention_days >= 0 && var.archive_retention_days <= 3650 && floor(var.archive_retention_days) == var.archive_retention_days
    error_message = "archive_retention_days must be a whole number from 0 to 3650."
  }
}

variable "descriptor" {
  type        = string
  description = "Optional kebab-case descriptor added to the bus and archive names; null keeps the names without it. Changing it replaces the bus and the archive."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }

  validation {
    condition     = var.descriptor == null ? true : length("evba-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}") <= 48
    error_message = "The archive name evba-<region_code>-<context>-<descriptor>-<env_type> must have at most 48 characters."
  }
}

variable "archive_description" {
  type        = string
  description = "Optional description of the event archive."
  default     = null

  validation {
    condition     = var.archive_description == null ? true : length(trimspace(var.archive_description)) > 0
    error_message = "archive_description must not be empty when set."
  }
}
