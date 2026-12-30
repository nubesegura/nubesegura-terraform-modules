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
  description = "Optional kebab-case descriptor that identifies the network inside the workload (naming segment)."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }
}

variable "cidr_block" {
  type        = string
  description = "IPv4 CIDR block of the VPC."

  validation {
    condition     = can(cidrnetmask(var.cidr_block))
    error_message = "cidr_block must be an IPv4 CIDR block."
  }
}

variable "subnet_newbits" {
  type        = number
  description = "Bits added to the VPC prefix for every subnet (8 gives /24 subnets in a /16)."
  default     = 8

  validation {
    condition     = var.subnet_newbits >= 1 && var.subnet_newbits <= 12
    error_message = "subnet_newbits must be from 1 to 12."
  }
}

variable "public_subnet_netnums" {
  type        = list(number)
  description = "Subnet numbers of the public subnets inside the VPC block, first zone first."
  default     = [1, 2]

  validation {
    condition     = length(var.public_subnet_netnums) == 2 && length(distinct(var.public_subnet_netnums)) == 2
    error_message = "public_subnet_netnums must hold two different numbers."
  }
}

variable "private_subnet_netnums" {
  type        = list(number)
  description = "Subnet numbers of the private subnets inside the VPC block, first zone first."
  default     = [11, 12]

  validation {
    condition     = length(var.private_subnet_netnums) == 2 && length(distinct(var.private_subnet_netnums)) == 2
    error_message = "private_subnet_netnums must hold two different numbers."
  }
}

variable "availability_zones" {
  type        = list(string)
  description = "The two zones of the subnets; null takes the first two zones of the Region."
  default     = null

  validation {
    condition     = var.availability_zones == null ? true : (length(var.availability_zones) == 2 && length(distinct(var.availability_zones)) == 2)
    error_message = "availability_zones must be null or two different zones."
  }
}

variable "create_nat_eip" {
  type        = bool
  description = "Create one Elastic IP for a NAT gateway; it is billed while it exists."
  default     = false
}

variable "public_subnet_tags" {
  type        = map(string)
  description = "Extra tags of the public subnets, added to Name. The key Name and the prefix aws: are refused."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k in keys(var.public_subnet_tags) : k != "Name" && !startswith(lower(k), "aws:")])
    error_message = "public_subnet_tags must not contain the key Name or a key with the prefix aws:."
  }
}

variable "private_subnet_tags" {
  type        = map(string)
  description = "Extra tags of the private subnets, added to Name. The key Name and the prefix aws: are refused."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k in keys(var.private_subnet_tags) : k != "Name" && !startswith(lower(k), "aws:")])
    error_message = "private_subnet_tags must not contain the key Name or a key with the prefix aws:."
  }
}
