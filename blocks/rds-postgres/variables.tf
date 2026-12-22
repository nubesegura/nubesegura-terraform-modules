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
  description = "Ids of the private subnets of the subnet group, in at least two zones."

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least two subnets."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Ids of the security groups of the instance."

  validation {
    condition     = length(var.security_group_ids) > 0 && alltrue([for s in var.security_group_ids : length(s) > 0])
    error_message = "security_group_ids must not be empty."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "Key ARN (not an alias) of the customer managed key that encrypts the storage and the master secret."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be the ARN of a KMS key (:key/...), not of an alias."
  }
}

variable "engine_major_version" {
  type        = string
  description = "PostgreSQL major version, for example 17; RDS picks and upgrades the minor version."

  validation {
    condition     = can(regex("^[1-9][0-9]$", var.engine_major_version))
    error_message = "engine_major_version must be a major number only, for example 17."
  }
}

variable "instance_class" {
  type        = string
  description = "Instance class, for example db.t4g.micro."

  validation {
    condition     = can(regex("^db\\.[a-z0-9]+\\.[a-z0-9]+$", var.instance_class))
    error_message = "instance_class must look like db.t4g.micro."
  }
}

variable "allocated_storage" {
  type        = number
  description = "Allocated gp3 storage in GB."
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20."
  }
}

variable "multi_az" {
  type        = bool
  description = "Standby copy in a second zone: survives a zone failure and roughly doubles the instance cost."
}

variable "port" {
  type        = number
  description = "Port of the database."
  default     = 5432

  validation {
    condition     = var.port >= 1150 && var.port <= 65535
    error_message = "port must be between 1150 and 65535."
  }
}

variable "db_name" {
  type        = string
  description = "Name of the initial database."

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{0,62}$", var.db_name))
    error_message = "db_name must start with a letter and hold lowercase letters, digits or underscores."
  }
}

variable "master_username" {
  type        = string
  description = "Master user name; only for administration, migrations and rotation."

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{2,30}$", var.master_username)) && !contains(["postgres", "admin", "administrator", "root", "sa", "master", "mysql", "rdsadmin"], var.master_username)
    error_message = "master_username must be a custom lowercase name of 3 to 31 characters, not an engine default."
  }
}

variable "master_rotation_days" {
  type        = number
  description = "Days between rotations of the master secret, which RDS manages without a function."

  validation {
    condition     = var.master_rotation_days >= 1 && var.master_rotation_days <= 1000 && floor(var.master_rotation_days) == var.master_rotation_days
    error_message = "master_rotation_days must be a whole number from 1 to 1000."
  }
}

variable "backup_retention_days" {
  type        = number
  description = "Days that automated backups are kept; a low value shortens the recovery window."
  default     = 15

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "backup_retention_days must be between 1 and 35."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Deletion protection; false lets the database be deleted."
  default     = true
}

variable "skip_final_snapshot" {
  type        = bool
  description = "true deletes the database without a final snapshot: the data is lost."
  default     = false
}

variable "final_snapshot_identifier" {
  type        = string
  description = "Name of the final snapshot; null builds it from the instance name. Ignored with skip_final_snapshot."
  default     = null

  validation {
    condition     = var.final_snapshot_identifier == null ? true : can(regex("^[a-zA-Z](-?[a-zA-Z0-9])*$", var.final_snapshot_identifier)) && length(var.final_snapshot_identifier) <= 255
    error_message = "final_snapshot_identifier must start with a letter and hold letters, digits and single hyphens, not at the end."
  }
}

variable "delete_automated_backups" {
  type        = bool
  description = "true removes the automated backups together with the instance."
  default     = false
}

variable "apply_immediately" {
  type        = bool
  description = "true applies changes at once, with a possible restart, instead of in the maintenance window."
  default     = false
}

variable "export_engine_logs" {
  type        = bool
  description = "false stops the export of the postgresql and upgrade logs to CloudWatch Logs."
  default     = true
}

variable "log_retention_days" {
  type        = number
  description = "Retention of the engine log groups in days."

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a retention value that CloudWatch Logs accepts."
  }
}
