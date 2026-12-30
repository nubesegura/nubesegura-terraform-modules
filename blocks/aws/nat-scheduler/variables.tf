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
  description = "Optional kebab-case descriptor that identifies the NAT gateway inside the workload (naming segment)."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }
}

variable "function_arn" {
  type        = string
  description = "ARN of the function that creates and deletes the NAT gateway; the schedules invoke it."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:lambda:[a-z0-9-]*:[0-9]{12}:function:.+$", var.function_arn))
    error_message = "function_arn must be a Lambda function ARN."
  }
}

variable "off_schedule" {
  type        = string
  description = "Schedule expression that removes the NAT gateway."

  validation {
    condition     = can(regex("^(cron|rate)[(].+[)]$", var.off_schedule))
    error_message = "off_schedule must be a cron() or rate() expression."
  }
}

variable "on_schedule" {
  type        = string
  description = "Schedule expression that creates the NAT gateway."

  validation {
    condition     = can(regex("^(cron|rate)[(].+[)]$", var.on_schedule))
    error_message = "on_schedule must be a cron() or rate() expression."
  }
}

variable "time_zone" {
  type        = string
  description = "IANA time zone of both schedules."

  validation {
    condition     = length(var.time_zone) > 0
    error_message = "time_zone must not be empty."
  }
}

variable "enabled" {
  type        = bool
  description = "Whether both schedules run; false leaves the NAT gateway as it is, with its cost."
  default     = true
}

variable "dead_letter_queue_arn" {
  type        = string
  description = "ARN of the dead-letter queue of the schedules."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.dead_letter_queue_arn))
    error_message = "dead_letter_queue_arn must be an SQS queue ARN."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key of the dead-letter queue."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a KMS key ARN."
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

variable "public_subnet_id" {
  type        = string
  description = "Public subnet where the function creates the NAT gateway."

  validation {
    condition     = length(var.public_subnet_id) > 0
    error_message = "public_subnet_id must not be empty."
  }
}

variable "eip_allocation_id" {
  type        = string
  description = "Allocation id of the Elastic IP of the NAT gateway."

  validation {
    condition     = length(var.eip_allocation_id) > 0
    error_message = "eip_allocation_id must not be empty."
  }
}

variable "private_route_table_id" {
  type        = string
  description = "Route table whose default route the function manages."

  validation {
    condition     = length(var.private_route_table_id) > 0
    error_message = "private_route_table_id must not be empty."
  }
}

variable "nat_gateway_tags" {
  type        = map(string)
  description = "Tags that the function puts on the NAT gateway besides Name; the statements require them."

  validation {
    condition     = alltrue([for k in ["team-owner", "project-name", "app-name", "repo-name", "env-type"] : try(length(var.nat_gateway_tags[k]) > 0, false)]) && !contains(keys(var.nat_gateway_tags), "Name")
    error_message = "nat_gateway_tags needs team-owner, project-name, app-name, repo-name and env-type, and no Name."
  }
}
