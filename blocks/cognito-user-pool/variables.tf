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
  description = "Kebab-case naming segment of the pool; null leaves it out. Changing it changes the pool name."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be null or lowercase kebab-case."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Deletion protection of the pool. false lets the pool and every user in it be deleted."
  default     = true
  nullable    = false
}

variable "user_pool_tier" {
  type        = string
  description = "Feature plan of the pool: LITE, ESSENTIALS or PLUS."
  default     = "LITE"
  nullable    = false

  validation {
    condition     = contains(["LITE", "ESSENTIALS", "PLUS"], var.user_pool_tier)
    error_message = "user_pool_tier must be LITE, ESSENTIALS or PLUS."
  }
}

variable "username_attributes" {
  type        = list(string)
  description = "Attributes used to sign in: email and/or phone_number. Fixed for the life of the pool."
  default     = ["email"]
  nullable    = false

  validation {
    condition     = length(var.username_attributes) > 0 && alltrue([for a in var.username_attributes : contains(["email", "phone_number"], a)])
    error_message = "username_attributes must hold email and/or phone_number."
  }
}

variable "username_case_sensitive" {
  type        = bool
  description = "Case sensitivity of user names; null writes no setting. Fixed for the life of the pool."
  default     = null
}

variable "password_minimum_length" {
  type        = number
  description = "Minimum password length, 12 to 99. All four character classes are always required."
  default     = 12
  nullable    = false

  validation {
    condition     = var.password_minimum_length >= 12 && var.password_minimum_length <= 99 && floor(var.password_minimum_length) == var.password_minimum_length
    error_message = "password_minimum_length must be a whole number from 12 to 99."
  }
}

variable "mfa_configuration" {
  type        = string
  description = "ON, OPTIONAL or OFF, with an authenticator app. OFF leaves sign-in with a password only."
  default     = "ON"
  nullable    = false

  validation {
    condition     = contains(["ON", "OPTIONAL", "OFF"], var.mfa_configuration)
    error_message = "mfa_configuration must be ON, OPTIONAL or OFF."
  }
}

variable "clients" {
  type = map(object({
    descriptor          = optional(string)
    explicit_auth_flows = optional(list(string), ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"])
    access_token_hours  = optional(number, 1)
    id_token_hours      = optional(number, 1)
    refresh_token_hours = optional(number, 24)
  }))
  description = "Public app clients (never with a secret). The key is the Terraform address and must stay stable; at most one client has no descriptor."
  default     = {}
  nullable    = false

  validation {
    condition = (
      length(distinct([for c in values(var.clients) : coalesce(c.descriptor, "-")])) == length(var.clients) &&
      alltrue([for c in values(var.clients) : c.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", c.descriptor))])
    )
    error_message = "client descriptors must be lowercase kebab-case and unique, and only one client may have none."
  }

  validation {
    condition = alltrue([for c in values(var.clients) : length(c.explicit_auth_flows) > 0 && alltrue([
      for f in c.explicit_auth_flows : contains(["ALLOW_ADMIN_USER_PASSWORD_AUTH", "ALLOW_CUSTOM_AUTH", "ALLOW_USER_PASSWORD_AUTH", "ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH", "ALLOW_USER_AUTH"], f)
    ])])
    error_message = "explicit_auth_flows must be a non-empty list of ALLOW_ values."
  }

  validation {
    condition = alltrue([for c in values(var.clients) : alltrue([
      c.access_token_hours >= 1 && c.access_token_hours <= 24 && floor(c.access_token_hours) == c.access_token_hours,
      c.id_token_hours >= 1 && c.id_token_hours <= 24 && floor(c.id_token_hours) == c.id_token_hours,
      c.refresh_token_hours >= 1 && c.refresh_token_hours <= 87600 && floor(c.refresh_token_hours) == c.refresh_token_hours,
    ])])
    error_message = "access and ID tokens last 1 to 24 whole hours, refresh tokens 1 to 87600."
  }
}
