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

variable "description" {
  type        = string
  description = "Description of the API; null for none."
  default     = null
}

variable "route_selection_expression" {
  type        = string
  description = "Expression that picks the route of a message."
  default     = "$request.body.action"
  nullable    = false
}

variable "authorizer" {
  type = object({
    function_name    = string
    invoke_arn       = string
    identity_sources = optional(list(string), ["route.request.header.Authorization"])
  })
  description = "Lambda authorizer of $connect. An empty identity_sources list relaxes it: the function is then called even when a request carries no credential and must refuse it itself."
  nullable    = false
}

variable "integrations" {
  type        = map(object({ function_name = string, invoke_arn = string }))
  description = "Lambda functions behind the routes, keyed by a name of your choice."
}

variable "routes" {
  type        = map(object({ integration = string, two_way = optional(bool, false) }))
  description = "Routes keyed by route key; $connect is required. two_way sends the function result back to the client. Only $connect is authorized."

  validation {
    condition     = contains(keys(var.routes), "$connect")
    error_message = "routes must hold $connect, the route that carries the authorizer."
  }

  validation {
    condition     = alltrue([for k, r in var.routes : contains(keys(var.integrations), r.integration)])
    error_message = "each route needs an integration declared in integrations."
  }

  validation {
    condition     = alltrue([for k, r in var.routes : can(regex("^([$](connect|disconnect|default)|[A-Za-z0-9_.-]+)$", k)) && !(r.two_way && contains(["$connect", "$disconnect"], k))])
    error_message = "route keys are $connect, $disconnect, $default or letters, digits, dot, dash and underscore; $connect and $disconnect cannot be two_way."
  }
}

variable "throttling" {
  type        = object({ rate_limit = number, burst_limit = number })
  description = "Default throttling of every route of the stage."

  validation {
    condition     = var.throttling.rate_limit > 0 && var.throttling.burst_limit > 0 && floor(var.throttling.burst_limit) == var.throttling.burst_limit
    error_message = "throttling limits must be greater than 0 and burst_limit a whole number."
  }
}

variable "route_throttling" {
  type        = map(object({ rate_limit = number, burst_limit = number }))
  description = "Throttling of single routes, keyed by route key."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k, t in var.route_throttling : contains(keys(var.routes), k) && t.rate_limit > 0 && t.burst_limit > 0 && floor(t.burst_limit) == t.burst_limit])
    error_message = "route_throttling keys must be routes, the limits greater than 0 and burst_limit a whole number."
  }
}

variable "access_log_format" {
  type        = string
  description = "Single line format of the access log. The default has no client address, header or query string; do not add credentials or message content."
  default     = "{\"requestId\":\"$context.requestId\",\"requestTimeEpoch\":\"$context.requestTimeEpoch\",\"connectionId\":\"$context.connectionId\",\"eventType\":\"$context.eventType\",\"routeKey\":\"$context.routeKey\",\"status\":\"$context.status\",\"integrationLatency\":\"$context.integrationLatency\",\"authorizeStatus\":\"$context.authorize.status\"}"
  nullable    = false
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key of the log group; its key policy must allow the CloudWatch Logs service for it."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a KMS key ARN (not an alias)."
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

variable "custom_domain" {
  type        = object({ domain_name = string, certificate_arn = string })
  description = "Regional custom domain mapped to the stage, with an issued certificate of the same Region; null for none. No DNS record is created."
  default     = null

  validation {
    condition     = var.custom_domain == null ? true : can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?[.])+[a-z]{2,63}$", var.custom_domain.domain_name))
    error_message = "custom_domain.domain_name must be a lowercase host name."
  }
}

variable "disable_execute_api_endpoint" {
  type        = bool
  description = "Close the generated execute-api endpoint, so clients use only the custom domain; needs custom_domain. stage_url then stops working."
  default     = false
  nullable    = false

  validation {
    condition     = var.disable_execute_api_endpoint ? var.custom_domain != null : true
    error_message = "disable_execute_api_endpoint needs custom_domain, or the API would have no address."
  }
}

variable "redeploy_token" {
  type        = string
  description = "Any new value forces a new deployment; needed after removing a route."
  default     = ""
  nullable    = false
}
