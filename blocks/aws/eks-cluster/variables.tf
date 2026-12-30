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
  description = "Optional kebab-case descriptor that identifies the cluster inside the workload (naming segment)."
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

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes version of the control plane, for example 1.33."
  nullable    = false

  validation {
    condition     = can(regex("^1\\.[0-9]{2}$", var.kubernetes_version))
    error_message = "kubernetes_version must be 1.NN, without a patch number."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets of the control plane network interfaces, in at least two zones."
  nullable    = false

  validation {
    condition     = length(var.subnet_ids) >= 2 && length(distinct(var.subnet_ids)) == length(var.subnet_ids)
    error_message = "subnet_ids must hold at least two different subnets."
  }
}

variable "secrets_kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the Kubernetes secrets."
  nullable    = false

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.secrets_kms_key_arn))
    error_message = "secrets_kms_key_arn must be a KMS key ARN, not an alias."
  }
}

variable "log_group_kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the control plane log group; its policy must let CloudWatch Logs use it."
  nullable    = false

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.log_group_kms_key_arn))
    error_message = "log_group_kms_key_arn must be a KMS key ARN, not an alias."
  }
}

variable "log_retention_days" {
  type        = number
  description = "Retention of the control plane log group in days."
  nullable    = false

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a retention value that CloudWatch Logs accepts."
  }
}

variable "service_ipv4_cidr" {
  type        = string
  description = "Private range of the Kubernetes service addresses, /12 to /24; null lets EKS choose. A change replaces the cluster."
  default     = null

  validation {
    condition = var.service_ipv4_cidr == null ? true : try(
      can(regex("^(10\\.|172\\.(1[6-9]|2[0-9]|3[01])\\.|192\\.168\\.)[0-9.]+/(1[2-9]|2[0-4])$", var.service_ipv4_cidr)) &&
      cidrhost(var.service_ipv4_cidr, 0) == split("/", var.service_ipv4_cidr)[0] &&
      (!startswith(var.service_ipv4_cidr, "192.168.") || tonumber(split("/", var.service_ipv4_cidr)[1]) >= 16),
      false
    )
    error_message = "service_ipv4_cidr must be null or a network address inside 10.0.0.0/8, 172.16.0.0/12 or 192.168.0.0/16, with a prefix from /12 to /24."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Deletion protection of the cluster. false relaxes protection: the cluster can then be deleted."
  default     = true
  nullable    = false
}
