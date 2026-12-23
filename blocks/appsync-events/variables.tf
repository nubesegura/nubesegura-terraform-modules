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

variable "cognito" {
  type        = object({ user_pool_id = string, allowed_client_ids = list(string) })
  description = "User pool of the same Region and the app clients of it that are accepted. The block builds an anchored expression from the ids."

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]_[A-Za-z0-9]+$", var.cognito.user_pool_id))
    error_message = "cognito.user_pool_id must be a user pool id."
  }

  validation {
    condition = try(
      length(var.cognito.allowed_client_ids) > 0 &&
      length(distinct(var.cognito.allowed_client_ids)) == length(var.cognito.allowed_client_ids) &&
      alltrue([for id in var.cognito.allowed_client_ids : can(regex("^[a-z0-9]{20,128}$", id))]),
    false)
    error_message = "cognito.allowed_client_ids needs at least one app client id, without repeats, each 20 to 128 lowercase letters or digits."
  }
}

variable "namespaces" {
  type = map(object({
    code_handlers        = string
    publish_auth_modes   = optional(list(string), ["AWS_IAM"])
    subscribe_auth_modes = optional(list(string), ["AMAZON_COGNITO_USER_POOLS"])
  }))
  description = "Channel namespaces keyed by name: handler code (null for none) and the modes that may publish and subscribe. Without handlers, every user of the accepted app clients reaches every channel of the namespace."

  validation {
    condition     = alltrue([for name in keys(var.namespaces) : can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,48}[A-Za-z0-9])?$", name))])
    error_message = "namespace names must be 1 to 50 letters, digits or inner hyphens."
  }

  validation {
    condition = alltrue([for n in values(var.namespaces) : alltrue([
      for modes in [n.publish_auth_modes, n.subscribe_auth_modes] : length(modes) > 0 && alltrue([for m in modes : contains(["AWS_IAM", "AMAZON_COGNITO_USER_POOLS"], m)])
    ])])
    error_message = "auth modes must be a non-empty list of AWS_IAM and AMAZON_COGNITO_USER_POOLS."
  }
}

variable "logs_role_descriptor" {
  type        = string
  description = "Naming segment of the logs role; null uses <descriptor>-logs."
  default     = null

  validation {
    condition     = var.logs_role_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.logs_role_descriptor))
    error_message = "logs_role_descriptor must be null or lowercase kebab-case."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key of the log group; its key policy must allow the CloudWatch Logs service for it."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a KMS key ARN (not an alias)."
  }
}

variable "log_retention_days" {
  type        = number
  description = "Retention of the log group in days."

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a retention value that CloudWatch Logs accepts."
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
