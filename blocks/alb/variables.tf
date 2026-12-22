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
  description = "Kebab-case descriptor that identifies the load balancer inside the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }
}

variable "vpc_id" {
  type        = string
  description = "Id of the VPC of the target groups."

  validation {
    condition     = length(var.vpc_id) > 0
    error_message = "vpc_id must not be empty."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Ids of the subnets of the load balancer, in at least two zones: public ones with internet_facing."

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least two subnets."
  }
}

variable "security_group_ids" {
  type        = list(string)
  description = "Ids of the security groups of the load balancer."

  validation {
    condition     = length(var.security_group_ids) > 0 && alltrue([for s in var.security_group_ids : length(s) > 0])
    error_message = "security_group_ids must not be empty."
  }
}

variable "certificate_arn" {
  type        = string
  description = "ARN of the ACM certificate of the HTTPS listener, in the Region of the load balancer."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:acm:[a-z0-9-]+:[0-9]{12}:certificate/.+$", var.certificate_arn))
    error_message = "certificate_arn must be the ARN of an ACM certificate."
  }
}

variable "access_logs_bucket" {
  type        = string
  description = "Name of the existing bucket that receives the access logs, in the same Region."

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.access_logs_bucket))
    error_message = "access_logs_bucket must be a bucket name, not an ARN or a path."
  }
}

variable "access_logs_prefix" {
  type        = string
  description = "Prefix of the access logs in the bucket, for example <repository>/<environment>."

  validation {
    condition     = can(regex("^[^/]+(/[^/]+)*$", var.access_logs_prefix)) && !strcontains(var.access_logs_prefix, "AWSLogs")
    error_message = "access_logs_prefix must not be empty, start or end with a slash, or contain AWSLogs."
  }
}

variable "internet_facing" {
  type        = bool
  description = "true gives the load balancer a public address: anyone allowed by its security groups can reach it."
  default     = false
  nullable    = false
}

variable "web_acl_arn" {
  type        = string
  description = "ARN of the regional web ACL to associate; null associates none. It must be known at plan time."
  default     = null

  validation {
    condition     = var.web_acl_arn == null ? true : can(regex("^arn:aws[a-z-]*:wafv2:[a-z0-9-]+:[0-9]{12}:regional/webacl/.+$", var.web_acl_arn))
    error_message = "web_acl_arn must be the ARN of a regional web ACL, or null."
  }
}

variable "allow_internet_without_web_acl" {
  type        = bool
  description = "true accepts an internet-facing load balancer with no web ACL in front of it."
  default     = false
  nullable    = false
}

variable "deletion_protection" {
  type        = bool
  description = "Deletion protection; false lets the load balancer be deleted."
  default     = true
  nullable    = false
}

variable "desync_mitigation_mode" {
  type        = string
  description = "strictest, or defensive, which also forwards requests that do not fully follow the HTTP standard."
  default     = "strictest"
  nullable    = false

  validation {
    condition     = contains(["strictest", "defensive"], var.desync_mitigation_mode)
    error_message = "desync_mitigation_mode must be strictest or defensive."
  }
}

variable "idle_timeout" {
  type        = number
  description = "Seconds that an idle connection stays open."
  default     = 60
  nullable    = false

  validation {
    condition     = var.idle_timeout >= 1 && var.idle_timeout <= 4000 && floor(var.idle_timeout) == var.idle_timeout
    error_message = "idle_timeout must be a whole number from 1 to 4000."
  }
}

variable "http_redirect" {
  type        = bool
  description = "true adds a listener on port 80 that only redirects to HTTPS."
  default     = false
  nullable    = false
}

variable "target_groups" {
  type = map(object({
    descriptor           = string
    target_type          = string
    port                 = number
    deregistration_delay = optional(number, 30)
    health_check = object({
      path                = string
      interval            = optional(number, 15)
      timeout             = optional(number, 5)
      healthy_threshold   = optional(number, 2)
      unhealthy_threshold = optional(number, 3)
      matcher             = optional(string, "200")
    })
  }))
  description = "HTTPS target groups by stable key; descriptor is the naming segment of each one and target_type is ip or instance."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for g in var.target_groups : contains(["ip", "instance"], g.target_type)])
    error_message = "target_type must be ip or instance."
  }

  validation {
    condition     = alltrue([for g in var.target_groups : can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", g.descriptor))])
    error_message = "each target group descriptor must be lowercase kebab-case."
  }

  validation {
    condition     = length(distinct([for g in var.target_groups : g.descriptor])) == length(var.target_groups)
    error_message = "each target group needs its own descriptor."
  }
}

variable "default_target_group" {
  type        = string
  description = "Key of the target group that gets what no rule matches, without a token check; null answers a fixed 404."
  default     = null

  validation {
    condition     = var.default_target_group == null ? true : contains(keys(var.target_groups), var.default_target_group)
    error_message = "default_target_group must be a key of target_groups."
  }
}

variable "rules" {
  type = map(object({
    priority      = number
    paths         = list(string)
    methods       = optional(list(string), [])
    target_group  = string
    without_token = optional(bool, false)
    token = optional(object({
      issuer        = string
      jwks_endpoint = string
      claims = optional(list(object({
        name   = string
        values = list(string)
        format = optional(string, "single-string")
      })), [])
    }))
  }))
  description = "Rules of the HTTPS listener by stable key. Each one has a token check or without_token = true, which leaves its paths open."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for r in var.rules : (r.token != null) != r.without_token])
    error_message = "each rule needs exactly one of token or without_token = true."
  }

  validation {
    condition     = length(distinct([for r in var.rules : r.priority])) == length(var.rules)
    error_message = "each rule needs its own priority."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.priority >= 1 && r.priority <= 50000 && floor(r.priority) == r.priority])
    error_message = "priority must be a whole number from 1 to 50000."
  }

  validation {
    condition     = alltrue([for r in var.rules : length(r.paths) > 0])
    error_message = "each rule needs at least one path."
  }

  # The load balancer accepts at most five condition values in a rule.
  validation {
    condition     = alltrue([for r in var.rules : length(r.paths) + length(r.methods) <= 5])
    error_message = "a rule accepts at most 5 values between paths and methods."
  }

  validation {
    condition     = alltrue([for r in var.rules : contains(keys(var.target_groups), r.target_group)])
    error_message = "the target_group of each rule must be a key of target_groups."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.token == null ? true : length(r.token.claims) > 0])
    error_message = "a token check needs at least one claim, for example aud or client_id."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.token == null ? true : startswith(r.token.issuer, "https://") && startswith(r.token.jwks_endpoint, "https://")])
    error_message = "the issuer and jwks_endpoint of a token check must be HTTPS addresses."
  }
}
