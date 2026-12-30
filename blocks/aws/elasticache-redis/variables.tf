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

variable "subnet_ids" {
  type        = list(string)
  description = "Ids of the private subnets of the subnet group; use two zones or more with more than one node."

  validation {
    condition     = length(var.subnet_ids) > 0 && alltrue([for s in var.subnet_ids : length(s) > 0])
    error_message = "subnet_ids must not be empty."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Ids of the security groups of the cache."

  validation {
    condition     = length(var.security_group_ids) > 0 && alltrue([for s in var.security_group_ids : length(s) > 0])
    error_message = "security_group_ids must not be empty."
  }
}

variable "engine_version" {
  type        = string
  description = "Redis OSS version; only 7.1, the last Redis OSS 7 release of ElastiCache."

  validation {
    condition     = var.engine_version == "7.1"
    error_message = "engine_version must be 7.1."
  }
}

variable "node_type" {
  type        = string
  description = "Node type, for example cache.t4g.micro."

  validation {
    condition     = can(regex("^cache\\.[a-z0-9]+\\.[a-z0-9]+$", var.node_type))
    error_message = "node_type must look like cache.t4g.micro."
  }
}

variable "cache_node_count" {
  type        = number
  description = "Number of nodes: 1 has no copy; 2 to 6 add replicas with automatic failover across zones, at the cost of each node."

  validation {
    condition     = var.cache_node_count >= 1 && var.cache_node_count <= 6 && floor(var.cache_node_count) == var.cache_node_count
    error_message = "cache_node_count must be a whole number from 1 to 6."
  }
}

variable "port" {
  type        = number
  description = "Port for client connections."
  default     = 6379

  validation {
    condition     = var.port >= 1024 && var.port <= 65535
    error_message = "port must be between 1024 and 65535."
  }
}

variable "use_service_managed_key" {
  type        = bool
  description = "true accepts encryption at rest with the key managed by the service instead of a customer managed key."
  default     = false
}

variable "kms_key_arn" {
  type        = string
  description = "Key ARN (not an alias) of the customer managed key for encryption at rest; required unless use_service_managed_key is true."
  default     = null

  validation {
    condition     = var.kms_key_arn != null || var.use_service_managed_key
    error_message = "kms_key_arn is required unless use_service_managed_key is true."
  }

  validation {
    condition     = var.kms_key_arn == null ? true : can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be the ARN of a KMS key (:key/...), not of an alias."
  }
}

variable "snapshot_retention_days" {
  type        = number
  description = "Days that automatic snapshots are kept; 0 turns backups off."
  default     = 1

  validation {
    condition     = var.snapshot_retention_days >= 0 && var.snapshot_retention_days <= 35 && floor(var.snapshot_retention_days) == var.snapshot_retention_days
    error_message = "snapshot_retention_days must be a whole number from 0 to 35."
  }
}

variable "apply_immediately" {
  type        = bool
  description = "true applies changes at once, with a possible restart, instead of in the maintenance window."
  default     = false
}
