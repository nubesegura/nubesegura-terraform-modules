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

variable "description" {
  type        = string
  description = "Description of the group; changing it replaces the group."

  validation {
    condition     = length(var.description) > 0 && length(var.description) <= 255
    error_message = "description must have 1 to 255 characters."
  }
}

variable "vpc_id" {
  type        = string
  description = "Id of the VPC of the group."

  validation {
    condition     = length(var.vpc_id) > 0
    error_message = "vpc_id must not be empty."
  }
}

variable "ingress_rules" {
  type = map(object({
    description                  = string
    ip_protocol                  = optional(string, "tcp")
    from_port                    = optional(number)
    to_port                      = optional(number)
    cidr_ipv4                    = optional(string)
    cidr_ipv6                    = optional(string)
    prefix_list_id               = optional(string)
    referenced_security_group_id = optional(string)
  }))
  description = "Inbound rules by a key chosen by the caller; a CIDR such as 0.0.0.0/0 opens the group to it."
  default     = {}

  validation {
    condition     = alltrue([for r in values(var.ingress_rules) : length([for p in [r.cidr_ipv4, r.cidr_ipv6, r.prefix_list_id, r.referenced_security_group_id] : p if p != null]) == 1])
    error_message = "every ingress_rules entry needs exactly one of cidr_ipv4, cidr_ipv6, prefix_list_id or referenced_security_group_id."
  }

  validation {
    condition     = alltrue([for r in values(var.ingress_rules) : r.ip_protocol == "-1" ? (r.from_port == null && r.to_port == null) : (r.from_port != null && r.to_port != null)])
    error_message = "every ingress_rules entry needs from_port and to_port, except with ip_protocol -1, which takes neither."
  }

  validation {
    condition     = alltrue([for r in values(var.ingress_rules) : length(r.description) > 0])
    error_message = "every ingress_rules entry needs a description."
  }
}

variable "egress_rules" {
  type = map(object({
    description                  = string
    ip_protocol                  = optional(string, "tcp")
    from_port                    = optional(number)
    to_port                      = optional(number)
    cidr_ipv4                    = optional(string)
    cidr_ipv6                    = optional(string)
    prefix_list_id               = optional(string)
    referenced_security_group_id = optional(string)
  }))
  description = "Outbound rules by a key chosen by the caller; with none the group has no egress."
  default     = {}

  validation {
    condition     = alltrue([for r in values(var.egress_rules) : length([for p in [r.cidr_ipv4, r.cidr_ipv6, r.prefix_list_id, r.referenced_security_group_id] : p if p != null]) == 1])
    error_message = "every egress_rules entry needs exactly one of cidr_ipv4, cidr_ipv6, prefix_list_id or referenced_security_group_id."
  }

  validation {
    condition     = alltrue([for r in values(var.egress_rules) : r.ip_protocol == "-1" ? (r.from_port == null && r.to_port == null) : (r.from_port != null && r.to_port != null)])
    error_message = "every egress_rules entry needs from_port and to_port, except with ip_protocol -1, which takes neither."
  }

  validation {
    condition     = alltrue([for r in values(var.egress_rules) : length(r.description) > 0])
    error_message = "every egress_rules entry needs a description."
  }
}
