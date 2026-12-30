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

variable "cognito" {
  type        = object({ user_pool_id = string, allowed_client_ids = list(string) })
  description = "User pool of the same Region and the app clients of it that are accepted. The block builds an anchored expression from the ids."

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]_[A-Za-z0-9]+$", var.cognito.user_pool_id))
    error_message = "cognito.user_pool_id must be a user pool id."
  }

  validation {
    condition = try(
      length(var.cognito.allowed_client_ids) > 0 &&
      length(distinct(var.cognito.allowed_client_ids)) == length(var.cognito.allowed_client_ids) &&
      alltrue([for id in var.cognito.allowed_client_ids : can(regex("^[a-z0-9]{20,128}$", id))]),
    false)
    error_message = "cognito.allowed_client_ids needs at least one app client id, without repeats, each 20 to 128 lowercase letters or digits."
  }
}

variable "schema" {
  type        = string
  description = "GraphQL schema definition."

  validation {
    condition     = length(var.schema) > 0
    error_message = "schema must not be empty."
  }
}

variable "lambda_data_sources" {
  type        = map(object({ function_arn = string }))
  description = "Lambda data sources keyed by data source name."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for name in keys(var.lambda_data_sources) : can(regex("^[_A-Za-z][_0-9A-Za-z]*$", name))])
    error_message = "data source names must be letters, digits and underscores."
  }
}

variable "dynamodb_data_sources" {
  type        = map(object({ table_name = string }))
  description = "DynamoDB data sources keyed by data source name."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for name in keys(var.dynamodb_data_sources) : can(regex("^[_A-Za-z][_0-9A-Za-z]*$", name)) && !contains(keys(var.lambda_data_sources), name)])
    error_message = "data source names must be letters, digits and underscores, and not repeat a Lambda data source."
  }
}

variable "data_source_statements" {
  type        = list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))
  description = "Statements of the policy of the data source role: what the data sources may call. Required with data sources."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for s in var.data_source_statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && length(s.actions) > 0 && length(s.resources) > 0])
    error_message = "each statement needs an alphanumeric sid, actions and resources."
  }

  validation {
    condition     = length(var.lambda_data_sources) + length(var.dynamodb_data_sources) == 0 || length(var.data_source_statements) > 0
    error_message = "data_source_statements is required when there are data sources."
  }
}

variable "resolvers" {
  type        = map(object({ type = string, field = string, data_source = string, code = optional(string) }))
  description = "Unit resolvers keyed by a name of your choice. code is APPSYNC_JS; null calls a Lambda data source directly."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([for r in values(var.resolvers) :
      contains(keys(var.lambda_data_sources), r.data_source) || (contains(keys(var.dynamodb_data_sources), r.data_source) && r.code != null)
    ])
    error_message = "each resolver needs a declared data source, and code when it is a DynamoDB one."
  }
}

variable "query_depth_limit" {
  type        = number
  description = "Maximum nesting depth of a query, 1 to 75."

  validation {
    condition     = var.query_depth_limit >= 1 && var.query_depth_limit <= 75 && floor(var.query_depth_limit) == var.query_depth_limit
    error_message = "query_depth_limit must be a whole number from 1 to 75."
  }
}

variable "resolver_count_limit" {
  type        = number
  description = "Maximum resolvers that one request may run, 1 to 10000."

  validation {
    condition     = var.resolver_count_limit >= 1 && var.resolver_count_limit <= 10000 && floor(var.resolver_count_limit) == var.resolver_count_limit
    error_message = "resolver_count_limit must be a whole number from 1 to 10000."
  }
}

variable "tracing" {
  type        = bool
  description = "X-Ray tracing of the API."
}

variable "introspection" {
  type        = bool
  description = "Let clients read the schema through introspection; false by default."
  default     = false
  nullable    = false
}

variable "data_source_role_descriptor" {
  type        = string
  description = "Naming segment of the data source role; null uses <descriptor>-gql-ds."
  default     = null

  validation {
    condition     = var.data_source_role_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.data_source_role_descriptor))
    error_message = "data_source_role_descriptor must be null or lowercase kebab-case."
  }
}

variable "logs_role_descriptor" {
  type        = string
  description = "Naming segment of the logs role; null uses <descriptor>-gql-logs."
  default     = null

  validation {
    condition     = var.logs_role_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.logs_role_descriptor))
    error_message = "logs_role_descriptor must be null or lowercase kebab-case."
  }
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

variable "permissions_boundary_name" {
  type        = string
  description = "Name of the permissions boundary policy that every role carries."

  validation {
    condition     = can(regex("^iamp-[a-z0-9]+-baseline-boundary-org$", var.permissions_boundary_name))
    error_message = "permissions_boundary_name must look like iamp-<region code>-baseline-boundary-org."
  }
}
