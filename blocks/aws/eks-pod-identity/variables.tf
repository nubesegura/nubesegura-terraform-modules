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

variable "cluster_name" {
  type        = string
  description = "Exact name of the EKS cluster; the trust policy and the association use it."
  nullable    = false

  validation {
    condition     = can(regex("^[0-9A-Za-z][0-9A-Za-z_-]{0,99}$", var.cluster_name))
    error_message = "cluster_name must be an exact EKS cluster name of 1 to 100 letters, digits, hyphens and underscores, without wildcards."
  }
}

variable "namespace" {
  type        = string
  description = "Exact Kubernetes namespace of the service account."
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "namespace must be an exact Kubernetes namespace name, without wildcards."
  }
}

variable "service_account" {
  type        = string
  description = "Exact name of the Kubernetes service account that assumes the role."
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$", var.service_account))
    error_message = "service_account must be an exact Kubernetes service account name, without wildcards."
  }
}

variable "permissions_boundary_name" {
  type        = string
  description = "Name of the permissions boundary policy that every role carries."

  validation {
    condition     = can(regex("^iamp-[a-z0-9]+-baseline-boundary-org$", var.permissions_boundary_name))
    error_message = "permissions_boundary_name must look like iamp-<region code>-baseline-boundary-org."
  }
}

variable "statements" {
  type        = list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))
  description = "Statements of the inline policy, the only permissions of the role."
  nullable    = false

  validation {
    condition     = length(var.statements) > 0
    error_message = "statements must not be empty."
  }

  validation {
    condition     = alltrue([for s in var.statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && length(s.actions) > 0 && length(s.resources) > 0])
    error_message = "each statement needs an alphanumeric sid, actions and resources."
  }

  validation {
    condition     = length(distinct([for s in var.statements : s.sid])) == length(var.statements)
    error_message = "every statement needs its own sid."
  }

  validation {
    condition     = alltrue([for a in flatten([for s in var.statements : s.actions]) : !can(regex("^([^:]*:)?[*?]*\\*[*?]*$", a))])
    error_message = "actions must not be * or <service>:*."
  }
}

variable "description" {
  type        = string
  description = "Description of the role; null builds one from the descriptor and the environment."
  default     = null

  validation {
    condition     = var.description == null ? true : length(var.description) <= 1000
    error_message = "description must have at most 1000 characters."
  }
}
