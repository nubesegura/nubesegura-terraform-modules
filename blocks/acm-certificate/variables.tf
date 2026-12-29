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

variable "domain_name" {
  type        = string
  description = "Full host name of the certificate, lowercase, at most 64 characters, no wildcard."

  validation {
    condition     = length(var.domain_name) <= 64 && can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?[.])+[a-z]{2,63}$", var.domain_name))
    error_message = "domain_name must be a lowercase full host name of at most 64 characters, without wildcard."
  }
}

variable "subject_alternative_names" {
  type        = list(string)
  description = "Additional host names of the same certificate, same rules as domain_name. Changing them replaces the certificate."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for h in var.subject_alternative_names : length(h) <= 64 && can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?[.])+[a-z]{2,63}$", h))])
    error_message = "subject_alternative_names must be lowercase full host names of at most 64 characters, without wildcard."
  }

  validation {
    condition     = length(distinct(var.subject_alternative_names)) == length(var.subject_alternative_names) && !contains(var.subject_alternative_names, var.domain_name)
    error_message = "subject_alternative_names must be unique and must not repeat domain_name."
  }
}

variable "wait_for_issuance" {
  type        = bool
  description = "Wait until ACM issues the certificate. false creates it and does not wait; certificate_arn is then null."
  default     = true
  nullable    = false
}

variable "issuance_timeout_minutes" {
  type        = number
  description = "Longest wait for the issuance, 1 to 120 minutes; used only while waiting."
  default     = 45
  nullable    = false

  validation {
    condition     = var.issuance_timeout_minutes >= 1 && var.issuance_timeout_minutes <= 120 && floor(var.issuance_timeout_minutes) == var.issuance_timeout_minutes
    error_message = "issuance_timeout_minutes must be a whole number from 1 to 120."
  }
}
