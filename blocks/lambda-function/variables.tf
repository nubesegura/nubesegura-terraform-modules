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

variable "service" {
  type        = string
  description = "Kebab-case descriptor that identifies the resource inside the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.service))
    error_message = "service must be lowercase kebab-case."
  }
}

variable "handler" {
  type        = string
  description = "Handler of the function."
  default     = "handler.handler"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.]+$", var.handler))
    error_message = "handler must be a module.function path."
  }
}

variable "memory_mb" {
  type        = number
  description = "Memory size in MB."

  validation {
    condition     = var.memory_mb >= 128 && var.memory_mb <= 10240
    error_message = "memory_mb must be from 128 to 10240."
  }
}

variable "timeout_s" {
  type        = number
  description = "Timeout in seconds."

  validation {
    condition     = var.timeout_s >= 1 && var.timeout_s <= 900
    error_message = "timeout_s must be from 1 to 900."
  }
}

variable "environment" {
  type        = map(string)
  description = "Environment variables of the function (names and ids only, no secrets)."
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.environment) : can(regex("^[A-Z][A-Z0-9_]*$", k))])
    error_message = "environment names must be upper case letters, digits and underscores."
  }
}

variable "statements" {
  type        = list(object({ sid = string, actions = list(string), resources = list(string), condition = optional(map(map(list(string))), {}) }))
  description = "Statements of the inline policy; the own-log statement and the conditional trace statement are added by the block."
  default     = []

  validation {
    condition     = alltrue([for s in var.statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && length(s.actions) > 0 && length(s.resources) > 0])
    error_message = "each statement needs an alphanumeric sid, actions and resources."
  }
}

variable "layers" {
  type        = list(string)
  description = "Layer version ARNs."
  default     = []

  validation {
    condition     = alltrue([for l in var.layers : l == null || can(regex("^arn:aws[a-z-]*:lambda:[a-z0-9-]*:[0-9]{12}:layer:.+:[0-9]+$", l))])
    error_message = "layers must be layer version ARNs (null only while the layer version is not known yet)."
  }
}

variable "tracing" {
  type        = bool
  description = "Active tracing; false passes the trace header through."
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

variable "artifact" {
  type        = object({ bucket = string, key = string, sha256_b64 = string })
  description = "S3 object that holds the function package and its SHA-256 (base64)."

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.artifact.bucket)) && length(var.artifact.key) > 0 && can(regex("^[A-Za-z0-9+/]{43}=$", var.artifact.sha256_b64))
    error_message = "artifact needs a bucket name, a key and a base64 SHA-256 (44 characters)."
  }
}

variable "sqs_source" {
  type        = object({ queue_arn = string, batch_size = number, maximum_concurrency = number, maximum_batching_window_s = number })
  description = "Queue that triggers the alias of the function (the function itself without the alias); null for none."
  default     = null

  validation {
    condition     = var.sqs_source == null ? true : (can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.sqs_source.queue_arn)) && var.sqs_source.batch_size >= 1 && var.sqs_source.batch_size <= 10 && var.sqs_source.maximum_concurrency >= 2 && var.sqs_source.maximum_concurrency <= 1000 && var.sqs_source.maximum_batching_window_s >= 0 && var.sqs_source.maximum_batching_window_s <= 300)
    error_message = "sqs_source needs an SQS ARN, batch_size 1-10, maximum_concurrency 2-1000 and a batching window of 0-300 seconds."
  }
}

variable "alarm_topic_arn" {
  type        = string
  description = "ARN of the topic notified by the error and throttle alarms."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]*:[0-9]{12}:.+$", var.alarm_topic_arn))
    error_message = "alarm_topic_arn must be an ARN of the sns service."
  }
}

variable "runtime" {
  type        = string
  description = "Lambda runtime of the function."

  validation {
    condition     = can(regex("^python3\\.[0-9]{1,2}$", var.runtime))
    error_message = "runtime must be a Python runtime such as python3.14."
  }
}

variable "architecture" {
  type        = string
  description = "Instruction set architecture of the function."

  validation {
    condition     = contains(["arm64", "x86_64"], var.architecture)
    error_message = "architecture must be arm64 or x86_64."
  }
}

variable "role_name_suffix" {
  type        = string
  description = "Kebab-case naming segment placed before the environment in the role and inline policy names (for example fnc); null for none."
  default     = null

  validation {
    condition     = var.role_name_suffix == null ? true : can(regex("^[a-z0-9]{1,16}(-[a-z0-9]{1,16})*$", var.role_name_suffix))
    error_message = "role_name_suffix must be null or lowercase kebab-case."
  }
}

variable "trust_source_account" {
  type        = bool
  description = "Add the aws:SourceAccount condition (this account) to the trust policy of the role."
  default     = false
}

variable "vpc" {
  type        = object({ subnet_ids = list(string), security_group_ids = list(string) })
  description = "Subnets and security groups of a function inside a VPC; the role gets the network interface permissions. null keeps it outside."
  default     = null

  validation {
    condition     = var.vpc == null ? true : (length(var.vpc.subnet_ids) > 0 && length(var.vpc.security_group_ids) > 0)
    error_message = "vpc needs at least one subnet id and one security group id."
  }

  validation {
    condition     = var.vpc == null ? true : !contains([for s in var.statements : s.sid], "VpcNetworkInterfaces")
    error_message = "with vpc, the block writes the VpcNetworkInterfaces statement: statements must not use that sid."
  }
}

variable "dead_letter" {
  type        = object({ queue_arn = string, kms_key_arn = optional(string) })
  description = "Queue that receives failed asynchronous invocations, with its customer managed key if it has one; the role may send to it and use the key through SQS. null for none."
  default     = null

  validation {
    condition     = var.dead_letter == null ? true : can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.dead_letter.queue_arn))
    error_message = "dead_letter.queue_arn must be an SQS ARN."
  }

  validation {
    condition     = try(var.dead_letter.kms_key_arn, null) == null ? true : can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.dead_letter.kms_key_arn))
    error_message = "dead_letter.kms_key_arn must be a KMS key ARN (not an alias)."
  }

  validation {
    condition     = var.dead_letter == null ? true : length(setintersection([for s in var.statements : s.sid], ["SendFailedInvocationsToDeadLetterQueue", "UseEnvironmentKeyForQueue"])) == 0
    error_message = "with dead_letter, the block writes its own statements: statements must not use their sids."
  }
}

variable "create_alias" {
  type        = bool
  description = "Publish versions and keep the live alias on the latest one. false creates neither: the alias outputs are null, and the queue mapping and the alarms use the function."
  default     = true
}

variable "alarms" {
  type = map(object({
    period              = optional(number, 60)
    threshold           = optional(number, 0)
    comparison_operator = optional(string, "GreaterThanThreshold")
    description         = optional(string)
  }))
  description = "Alarms to create, keyed errors and/or throttles; an empty map creates none. By default both fire when the sum over 60 seconds is greater than 0."
  default     = { errors = {}, throttles = {} }
  nullable    = false

  validation {
    condition     = alltrue([for k in keys(var.alarms) : contains(["errors", "throttles"], k)])
    error_message = "alarms keys must be errors or throttles."
  }

  validation {
    condition = alltrue([for a in values(var.alarms) :
      (a.period == 10 || a.period == 30 || (a.period >= 60 && a.period % 60 == 0)) &&
      ((a.comparison_operator == "GreaterThanThreshold" && a.threshold >= 0) || (a.comparison_operator == "GreaterThanOrEqualToThreshold" && a.threshold >= 1))
    ])
    error_message = "each alarm needs a period of 10, 30 or a multiple of 60 seconds, and GreaterThanThreshold with a threshold from 0 or GreaterThanOrEqualToThreshold with a threshold from 1."
  }
}

variable "description" {
  type        = string
  description = "Description of the function; null for none."
  default     = null

  validation {
    condition     = var.description == null ? true : length(var.description) <= 256
    error_message = "description must have at most 256 characters."
  }
}

variable "log_group_kms_key_arn" {
  type        = string
  description = "ARN of a customer managed key for the log group; its key policy must allow the CloudWatch Logs service for this group. null keeps the service-managed key."
  default     = null

  validation {
    condition     = var.log_group_kms_key_arn == null ? true : can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]*:[0-9]{12}:key/.+$", var.log_group_kms_key_arn))
    error_message = "log_group_kms_key_arn must be a KMS key ARN (not an alias)."
  }
}

variable "stream_source" {
  type = object({
    stream_arn                = string
    batch_size                = number
    maximum_retry_attempts    = number
    starting_position         = optional(string, "LATEST")
    maximum_batching_window_s = optional(number, 0)
    bisect_on_error           = optional(bool, true)
    filter_patterns           = optional(list(string), [])
    failure_queue_arn         = optional(string)
  })
  description = "Table or data stream that triggers the alias of the function (the function itself without the alias), with partial batch failures reported; statements must grant the stream, failure queue and key permissions. null for none."
  default     = null

  validation {
    condition     = var.stream_source == null ? true : can(regex("^arn:aws[a-z-]*:(dynamodb:[a-z0-9-]*:[0-9]{12}:table/[^/]+/stream/|kinesis:[a-z0-9-]*:[0-9]{12}:stream/).+$", var.stream_source.stream_arn))
    error_message = "stream_source.stream_arn must be a DynamoDB or Kinesis stream ARN."
  }

  validation {
    condition     = var.stream_source == null ? true : (var.stream_source.batch_size >= 1 && var.stream_source.batch_size <= 10000 && var.stream_source.maximum_retry_attempts >= -1 && var.stream_source.maximum_retry_attempts <= 10000 && var.stream_source.maximum_batching_window_s >= 0 && var.stream_source.maximum_batching_window_s <= 300 && contains(["LATEST", "TRIM_HORIZON"], var.stream_source.starting_position))
    error_message = "stream_source needs batch_size 1-10000, maximum_retry_attempts -1 to 10000, a batching window of 0-300 seconds and LATEST or TRIM_HORIZON."
  }

  validation {
    condition     = var.stream_source == null ? true : (length(var.stream_source.filter_patterns) <= 10 && alltrue([for p in var.stream_source.filter_patterns : can(jsondecode(p))]))
    error_message = "stream_source.filter_patterns must hold at most 10 JSON patterns."
  }

  validation {
    condition     = var.stream_source == null ? true : (var.stream_source.failure_queue_arn == null ? true : can(regex("^arn:aws[a-z-]*:sqs:[a-z0-9-]*:[0-9]{12}:.+$", var.stream_source.failure_queue_arn)))
    error_message = "stream_source.failure_queue_arn must be null or an SQS ARN."
  }
}

variable "role_descriptor" {
  type        = string
  description = "Kebab-case naming segment that replaces service in the role and inline policy names, for a role named apart from its function; not with role_name_suffix. null uses service."
  default     = null

  validation {
    condition     = var.role_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.role_descriptor))
    error_message = "role_descriptor must be null or lowercase kebab-case."
  }

  validation {
    condition     = var.role_descriptor == null || var.role_name_suffix == null
    error_message = "role_descriptor replaces the service and suffix segments: do not set role_name_suffix with it."
  }
}
