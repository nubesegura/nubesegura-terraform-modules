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

variable "name_descriptor" {
  type        = string
  description = "Kebab-case descriptor that identifies the resource inside the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.name_descriptor))
    error_message = "name_descriptor must be lowercase kebab-case."
  }
}

variable "description" {
  type        = string
  description = "Rule description."

  validation {
    condition     = length(var.description) > 0 && length(var.description) <= 512
    error_message = "description must have 1 to 512 characters."
  }
}

variable "bus_name" {
  type        = string
  description = "Name of the event bus."

  validation {
    condition     = length(var.bus_name) > 0
    error_message = "bus_name must not be empty."
  }
}

variable "event_pattern" {
  type        = map(list(string))
  description = "Event pattern: attribute name to the list of accepted values. Use this or event_pattern_json."
  default     = null

  validation {
    condition     = var.event_pattern == null ? true : length(var.event_pattern) > 0
    error_message = "event_pattern must not be empty."
  }
}

variable "event_pattern_json" {
  type        = string
  description = "Event pattern as JSON text, for nested patterns (detail, prefix, wildcard, $or). Use this or event_pattern."
  default     = null

  validation {
    condition     = (var.event_pattern == null) != (var.event_pattern_json == null)
    error_message = "Set exactly one of event_pattern and event_pattern_json."
  }

  validation {
    condition     = var.event_pattern_json == null ? true : try(length(keys(jsondecode(var.event_pattern_json))) > 0, false)
    error_message = "event_pattern_json must be a non-empty JSON object."
  }
}

variable "target" {
  type        = object({ id = string, arn = string, max_age = number, max_retries = number, dlq_arn = string })
  description = "Single target with its retry policy and dead-letter queue."

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{1,64}$", var.target.id))
    error_message = "target.id must be 1 to 64 letters, digits, dash or underscore."
  }

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:[a-z0-9-]+:[a-z0-9-]*:[0-9]{12}:.+$", var.target.arn)) && can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.target.dlq_arn))
    error_message = "target.arn must be an ARN and target.dlq_arn an SQS ARN."
  }

  validation {
    condition     = var.target.max_age >= 60 && var.target.max_age <= 86400 && var.target.max_retries >= 0 && var.target.max_retries <= 185
    error_message = "retry policy: max_age 60 to 86400 seconds, max_retries 0 to 185."
  }
}

variable "target_role_arn" {
  type        = string
  description = "ARN of the role EventBridge assumes to invoke the target. Required with ecs_target."
  default     = null

  validation {
    condition     = var.target_role_arn == null ? true : can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:role/.+$", var.target_role_arn))
    error_message = "target_role_arn must be an IAM role ARN."
  }
}

variable "ecs_target" {
  type = object({
    task_definition_arn     = string
    subnet_ids              = list(string)
    security_group_ids      = list(string)
    task_count              = optional(number, 1)
    platform_version        = optional(string, "LATEST")
    assign_public_ip        = optional(bool, false)
    propagate_tags          = optional(string)
    enable_ecs_managed_tags = optional(bool, false)
    tags                    = optional(map(string))
  })
  description = "ECS Fargate task started by the rule (target.arn is the cluster). assign_public_ip = true gives the task a public address and weakens the default."
  default     = null

  validation {
    condition     = var.ecs_target == null ? true : var.target_role_arn != null
    error_message = "ecs_target needs target_role_arn."
  }

  validation {
    condition     = var.ecs_target == null ? true : length(var.ecs_target.subnet_ids) > 0 && length(var.ecs_target.security_group_ids) > 0
    error_message = "ecs_target needs at least one subnet and one security group."
  }
}

variable "input_transformer" {
  type = object({
    input_paths    = optional(map(string))
    input_template = string
  })
  description = "Rewrites the event before it reaches the target. Without it the raw event is sent."
  default     = null
}
