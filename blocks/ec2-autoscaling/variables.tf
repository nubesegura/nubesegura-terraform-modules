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
  description = "Kebab-case descriptor that identifies the group inside the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }
}

variable "image_id" {
  type        = string
  description = "Id of the image (ami-...). An SSM alias is refused: with it a rollback cannot return to the previous image."

  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.image_id))
    error_message = "image_id must be an image id (ami-...), not an SSM alias."
  }
}

variable "instance_type" {
  type        = string
  description = "Instance type of the servers."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*\\.[a-z0-9-]+$", var.instance_type))
    error_message = "instance_type must look like family.size."
  }
}

variable "instance_profile_arn" {
  type        = string
  description = "ARN of the IAM instance profile of the servers."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:instance-profile/.+$", var.instance_profile_arn))
    error_message = "instance_profile_arn must be the ARN of an IAM instance profile."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Ids of the security groups of the servers."

  validation {
    condition     = length(var.security_group_ids) > 0 && alltrue([for s in var.security_group_ids : length(s) > 0])
    error_message = "security_group_ids must not be empty."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Ids of the subnets of the servers, private ones, in at least two zones."

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least two subnets."
  }
}

variable "user_data_base64" {
  type        = string
  description = "User data in base64, up to 16 KB decoded; null sets none. No secrets: it can be read from the template."
  default     = null

  validation {
    condition     = var.user_data_base64 == null ? true : can(regex("^[A-Za-z0-9+/]*={0,2}$", var.user_data_base64)) && length(var.user_data_base64) % 4 == 0
    error_message = "user_data_base64 must be base64 without line breaks."
  }

  validation {
    condition     = var.user_data_base64 == null ? true : length(var.user_data_base64) / 4 * 3 - (length(var.user_data_base64) - length(trimsuffix(trimsuffix(var.user_data_base64, "="), "="))) <= 16384
    error_message = "user_data_base64 must be at most 16 KB decoded."
  }
}

variable "root_volume" {
  type = object({
    device_name = optional(string, "/dev/xvda")
    size_gb     = optional(number, 8)
    type        = optional(string, "gp3")
    kms_key_arn = optional(string)
  })
  description = "Root volume, always encrypted and deleted with its server. A null kms_key_arn uses the account default key for EBS."
  default     = {}
  nullable    = false

  validation {
    condition     = var.root_volume.size_gb >= 1 && floor(var.root_volume.size_gb) == var.root_volume.size_gb
    error_message = "root_volume.size_gb must be a whole number of 1 or more."
  }

  validation {
    condition     = var.root_volume.type == "gp3"
    error_message = "root_volume.type must be gp3."
  }

  validation {
    condition     = var.root_volume.kms_key_arn == null ? true : can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:(key|alias)/.+$", var.root_volume.kms_key_arn))
    error_message = "root_volume.kms_key_arn must be the ARN of a KMS key or alias, or null."
  }
}

variable "cpu_credits" {
  type        = string
  description = "standard or unlimited (which can add charges); null for instance types without CPU credits."
  default     = "standard"

  validation {
    condition     = var.cpu_credits == null ? true : contains(["standard", "unlimited"], var.cpu_credits)
    error_message = "cpu_credits must be standard, unlimited or null."
  }
}

variable "instance_termination_protection" {
  type        = bool
  description = "true turns on API termination protection of the servers; the group can still terminate them."
  default     = false
  nullable    = false
}

variable "min_size" {
  type        = number
  description = "Minimum number of servers."

  validation {
    condition     = var.min_size >= 1 && floor(var.min_size) == var.min_size
    error_message = "min_size must be a whole number of 1 or more."
  }
}

variable "max_size" {
  type        = number
  description = "Maximum number of servers; more than min_size, so a replacement can launch before it terminates."

  validation {
    condition     = var.max_size > var.min_size && floor(var.max_size) == var.max_size
    error_message = "max_size must be a whole number greater than min_size."
  }
}

variable "target_group_arns" {
  type        = list(string)
  description = "Target groups that the servers register in. With none the group uses the EC2 health check, else the ELB one."
  default     = []
  nullable    = false
}

variable "health_check_grace_period" {
  type        = number
  description = "Seconds in service before the health checks count; less than default_instance_warmup."
  default     = 60
  nullable    = false

  validation {
    condition     = var.health_check_grace_period >= 0 && var.health_check_grace_period < var.default_instance_warmup
    error_message = "health_check_grace_period must be 0 or more and less than default_instance_warmup."
  }
}

variable "default_instance_warmup" {
  type        = number
  description = "Seconds before a new server counts in the group metrics."
  default     = 120
  nullable    = false
}

variable "launch_hook" {
  type = object({
    heartbeat_seconds = optional(number, 600)
    default_result    = optional(string, "CONTINUE")
  })
  description = "Hook that holds a new server until it completes the action or the time ends."
  default     = {}
  nullable    = false

  validation {
    condition     = var.launch_hook.heartbeat_seconds >= 30 && var.launch_hook.heartbeat_seconds <= 7200
    error_message = "launch_hook.heartbeat_seconds must be from 30 to 7200."
  }

  validation {
    condition     = contains(["CONTINUE", "ABANDON"], var.launch_hook.default_result)
    error_message = "launch_hook.default_result must be CONTINUE or ABANDON."
  }
}

variable "termination_hook" {
  type = object({
    descriptor        = optional(string, "drain")
    heartbeat_seconds = number
    default_result    = optional(string, "CONTINUE")
  })
  description = "Hook that holds a server before it is terminated; null creates none. descriptor is a naming segment."
  default     = null

  validation {
    condition     = var.termination_hook == null ? true : can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", var.termination_hook.descriptor)) && var.termination_hook.descriptor != "launch"
    error_message = "termination_hook.descriptor must be lowercase kebab-case and not launch."
  }

  validation {
    condition     = var.termination_hook == null ? true : var.termination_hook.heartbeat_seconds >= 30 && var.termination_hook.heartbeat_seconds <= 7200
    error_message = "termination_hook.heartbeat_seconds must be from 30 to 7200."
  }

  validation {
    condition     = var.termination_hook == null ? true : contains(["CONTINUE", "ABANDON"], var.termination_hook.default_result)
    error_message = "termination_hook.default_result must be CONTINUE or ABANDON."
  }
}

variable "target_tracking" {
  type = map(object({
    target_value           = number
    predefined_metric_type = string
    resource_label         = optional(string)
  }))
  description = "Target tracking policies by stable key, which is a naming segment. resource_label goes only, and always, with ALBRequestCountPerTarget."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k, p in var.target_tracking : can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", k))])
    error_message = "each key of target_tracking must be lowercase kebab-case."
  }

  validation {
    condition     = alltrue([for p in var.target_tracking : contains(["ASGAverageCPUUtilization", "ASGAverageNetworkIn", "ASGAverageNetworkOut", "ALBRequestCountPerTarget"], p.predefined_metric_type)])
    error_message = "predefined_metric_type must be ASGAverageCPUUtilization, ASGAverageNetworkIn, ASGAverageNetworkOut or ALBRequestCountPerTarget."
  }

  validation {
    condition     = alltrue([for p in var.target_tracking : (p.resource_label != null) == (p.predefined_metric_type == "ALBRequestCountPerTarget")])
    error_message = "resource_label is required with ALBRequestCountPerTarget and not allowed with other metrics."
  }
}

variable "capacity_timeout" {
  type        = string
  description = "How long the first creation waits for the servers, for example 15m."
  default     = "15m"
  nullable    = false

  validation {
    condition     = can(regex("^([0-9]+[smh])+$", var.capacity_timeout))
    error_message = "capacity_timeout must be a duration, for example 15m."
  }
}

variable "propagated_tags" {
  type        = map(string)
  description = "Tags of the group, servers, volumes and network interfaces, which default_tags do not reach. Without Name."

  validation {
    condition     = length(var.propagated_tags) > 0 && !contains(keys(var.propagated_tags), "Name")
    error_message = "propagated_tags must not be empty and must not contain Name, which the block builds."
  }
}
