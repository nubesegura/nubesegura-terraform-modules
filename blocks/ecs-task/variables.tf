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


variable "container_name" {
  type        = string
  description = "Name of the container, also the log stream prefix; the service and the event targets refer to it."

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,254}$", var.container_name))
    error_message = "container_name must be 1 to 255 letters, digits, hyphens or underscores."
  }
}

variable "image" {
  type        = string
  description = "Image with a tag or a sha256 digest; the tag latest is not accepted."

  validation {
    condition     = can(regex("@sha256:[a-f0-9]{64}$", var.image)) || can(regex("/[^/:@ ]+:[A-Za-z0-9_][A-Za-z0-9._-]{0,127}$", var.image)) || can(regex("^[^/:@ ]+:[A-Za-z0-9_][A-Za-z0-9._-]{0,127}$", var.image))
    error_message = "image must end with a tag or with @sha256:<digest>."
  }

  validation {
    condition     = !can(regex(":latest(@|$)", var.image))
    error_message = "image must not use the tag latest."
  }
}

variable "repository_arn" {
  type        = string
  description = "ARN of the ECR repository of the image; the execution role can pull from this repository only."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:ecr:[a-z0-9-]*:[0-9]{12}:repository/[a-z0-9._/-]+$", var.repository_arn))
    error_message = "repository_arn must be the ARN of one ECR repository."
  }
}

variable "cpu" {
  type        = number
  description = "Fargate CPU units of the task."

  validation {
    condition     = contains([256, 512, 1024, 2048, 4096, 8192, 16384], var.cpu)
    error_message = "cpu must be 256, 512, 1024, 2048, 4096, 8192 or 16384."
  }
}

variable "memory_mb" {
  type        = number
  description = "Fargate memory of the task in MiB; the accepted values depend on cpu."

  validation {
    condition     = var.memory_mb >= 512 && var.memory_mb <= 122880 && floor(var.memory_mb) == var.memory_mb
    error_message = "memory_mb must be a whole number from 512 to 122880."
  }
}

variable "architecture" {
  type        = string
  description = "Instruction set architecture of the task."
  default     = "arm64"
  nullable    = false

  validation {
    condition     = contains(["arm64", "x86_64"], var.architecture)
    error_message = "architecture must be arm64 or x86_64."
  }
}

variable "container_port" {
  type        = number
  description = "TCP port that the container listens on; null for a task without a port."
  default     = null

  validation {
    condition     = var.container_port == null ? true : (var.container_port >= 1 && var.container_port <= 65535 && floor(var.container_port) == var.container_port)
    error_message = "container_port must be null or a port from 1 to 65535."
  }
}

variable "environment" {
  type        = map(string)
  description = "Environment variables of the container. They are readable in the plan and the state: pass secret ARNs, never secret values."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k in keys(var.environment) : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", k))])
    error_message = "environment names must be letters, digits and underscores and not start with a digit."
  }
}

variable "writable_volumes" {
  type        = map(string)
  description = "Ephemeral volumes, keyed by volume name, with the path where each is mounted: the only writable paths."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for name, path in var.writable_volumes : can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,254}$", name)) && can(regex("^/[^ ]+$", path))])
    error_message = "writable_volumes needs volume names of letters, digits, hyphens or underscores and absolute paths other than /."
  }

  validation {
    condition     = length(distinct(values(var.writable_volumes))) == length(var.writable_volumes)
    error_message = "writable_volumes paths must be unique."
  }
}

variable "statements" {
  type        = list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))
  description = "Statements of the inline policy of the task role; without them the role has no policy."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for s in var.statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && length(s.actions) > 0 && length(s.resources) > 0])
    error_message = "each statement needs an alphanumeric sid, actions and resources."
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

variable "skip_destroy" {
  type        = bool
  description = "Keep old revisions active when the definition changes or is destroyed, so that a service can go back to them. false deregisters them."
  default     = true
  nullable    = false
}
