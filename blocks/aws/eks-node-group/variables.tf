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
    error_message = "region_code must be a Region name without dashes, for example useast2."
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
  description = "Optional kebab-case descriptor that identifies the node group inside the workload (naming segment)."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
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

variable "cluster_name" {
  type        = string
  description = "Exact name of the EKS cluster the nodes join."
  nullable    = false

  validation {
    condition     = can(regex("^[0-9A-Za-z][0-9A-Za-z_-]{0,99}$", var.cluster_name))
    error_message = "cluster_name must be an exact EKS cluster name of 1 to 100 letters, digits, hyphens and underscores, without wildcards."
  }
}

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes version of the nodes; null takes the version of the cluster at creation. Set it to upgrade the nodes and to detect drift."
  default     = null

  validation {
    condition     = var.kubernetes_version == null ? true : can(regex("^1\\.[0-9]{2}$", var.kubernetes_version))
    error_message = "kubernetes_version must be null or 1.NN, without a patch number."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets of the nodes."
  nullable    = false

  validation {
    condition     = length(var.subnet_ids) >= 2 && length(distinct(var.subnet_ids)) == length(var.subnet_ids)
    error_message = "subnet_ids must hold at least two different subnets."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups of the nodes. With a launch template EKS does not add the cluster security group: pass it too."
  nullable    = false

  validation {
    condition     = length(var.security_group_ids) >= 1
    error_message = "security_group_ids must hold at least one security group."
  }
}

variable "instance_types" {
  type        = list(string)
  description = "Instance types of the node group; their architecture must match ami_type."
  nullable    = false

  validation {
    condition     = length(var.instance_types) >= 1
    error_message = "instance_types must hold at least one instance type."
  }
}

variable "ami_type" {
  type        = string
  description = "Amazon Linux 2023 node image type. Only types whose root device is /dev/xvda are accepted, so the encrypted disk is the root disk."
  default     = "AL2023_ARM_64_STANDARD"
  nullable    = false

  validation {
    condition = contains([
      "AL2023_ARM_64_STANDARD", "AL2023_ARM_64_NVIDIA", "AL2023_x86_64_STANDARD", "AL2023_x86_64_NEURON", "AL2023_x86_64_NVIDIA",
    ], var.ami_type)
    error_message = "ami_type must be an AL2023_* type of EKS; Amazon Linux 2, Bottlerocket, Windows and CUSTOM are not supported."
  }
}

variable "capacity_type" {
  type        = string
  description = "ON_DEMAND or SPOT."
  default     = "ON_DEMAND"
  nullable    = false

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.capacity_type)
    error_message = "capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "scaling" {
  type        = object({ min = number, desired = number, max = number })
  description = "Number of nodes."
  nullable    = false

  validation {
    condition = try(
      var.scaling.min >= 1 && var.scaling.min <= var.scaling.desired && var.scaling.desired <= var.scaling.max &&
      alltrue([for n in [var.scaling.min, var.scaling.desired, var.scaling.max] : floor(n) == n]),
      false
    )
    error_message = "scaling needs whole numbers with 1 <= min <= desired <= max."
  }
}

variable "volume_kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the node disks; its policy must let the Auto Scaling service-linked role use it."
  nullable    = false

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.volume_kms_key_arn))
    error_message = "volume_kms_key_arn must be a KMS key ARN, not an alias."
  }
}

variable "volume_size_gb" {
  type        = number
  description = "Size of the node disk in GiB, 20 to 100."
  default     = 20
  nullable    = false

  validation {
    condition     = var.volume_size_gb >= 20 && var.volume_size_gb <= 100 && floor(var.volume_size_gb) == var.volume_size_gb
    error_message = "volume_size_gb must be a whole number from 20 to 100."
  }
}

variable "taints" {
  type        = list(object({ key = string, value = optional(string), effect = string }))
  description = "Kubernetes taints of the nodes."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for t in var.taints : contains(["NO_SCHEDULE", "NO_EXECUTE", "PREFER_NO_SCHEDULE"], t.effect)])
    error_message = "every taint effect must be NO_SCHEDULE, NO_EXECUTE or PREFER_NO_SCHEDULE."
  }
}

variable "propagated_tags" {
  type        = map(string)
  description = "Tags of the instances, volumes and network interfaces, which default_tags do not reach. Without Name."
  nullable    = false

  validation {
    condition     = length(var.propagated_tags) > 0 && !contains(keys(var.propagated_tags), "Name")
    error_message = "propagated_tags must not be empty and must not contain Name, which the block builds."
  }
}

variable "instance_tags" {
  type        = map(string)
  description = "Extra tags of the instances only. Without Name and without the keys of propagated_tags."
  default     = {}
  nullable    = false

  validation {
    condition     = !contains(keys(var.instance_tags), "Name")
    error_message = "instance_tags must not contain Name, which the block builds."
  }

  validation {
    condition     = length(setintersection(keys(var.instance_tags), keys(var.propagated_tags))) == 0
    error_message = "instance_tags must not repeat a key of propagated_tags: it cannot override those tags on instances."
  }
}
