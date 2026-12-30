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

variable "cluster_arn" {
  type        = string
  description = "ARN of the ECS cluster. Changing it replaces the service."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:ecs:[a-z0-9-]+:[0-9]{12}:cluster/.+$", var.cluster_arn))
    error_message = "cluster_arn must be the ARN of an ECS cluster."
  }
}

variable "task_definition_arn" {
  type        = string
  description = "ARN of the task definition with its revision; a new revision starts a deployment."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:ecs:[a-z0-9-]+:[0-9]{12}:task-definition/[^:]+:[0-9]+$", var.task_definition_arn))
    error_message = "task_definition_arn must be a task definition ARN that ends with its revision number."
  }
}

variable "desired_count" {
  type        = number
  description = "Number of tasks to keep running."

  validation {
    condition     = var.desired_count >= 0 && floor(var.desired_count) == var.desired_count
    error_message = "desired_count must be a whole number, 0 or more."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Ids of the private subnets of the tasks. The tasks never get a public address."

  validation {
    condition     = length(var.subnet_ids) > 0 && alltrue([for s in var.subnet_ids : length(s) > 0])
    error_message = "subnet_ids must not be empty."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Ids of the security groups of the tasks."

  validation {
    condition     = length(var.security_group_ids) > 0 && alltrue([for s in var.security_group_ids : length(s) > 0])
    error_message = "security_group_ids must not be empty, or ECS would use the default group of the VPC."
  }
}

variable "load_balancer" {
  type = object({
    target_group_arn = string
    container_name   = string
    container_port   = number
  })
  description = "Target group that the tasks register in, with the container and port that receive the traffic. null is a service without a load balancer."
  default     = null
}

variable "health_check_grace_period_seconds" {
  type        = number
  description = "Seconds that a new task has before failed load balancer health checks count. Ignored without load_balancer."
  default     = 60
  nullable    = false

  validation {
    condition     = var.health_check_grace_period_seconds >= 0 && floor(var.health_check_grace_period_seconds) == var.health_check_grace_period_seconds
    error_message = "health_check_grace_period_seconds must be a whole number, 0 or more."
  }
}

variable "wait_for_steady_state" {
  type        = bool
  description = "true makes the apply wait until the deployment is stable and fail if it is rolled back. false ends the apply sooner and can succeed with a version that is rolled back afterwards."
  default     = true
  nullable    = false
}
