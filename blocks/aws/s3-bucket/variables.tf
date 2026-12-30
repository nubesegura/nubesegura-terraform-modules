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

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer managed key that encrypts the objects (with a bucket key). Required unless use_service_managed_key is true."
  default     = null

  validation {
    condition     = var.use_service_managed_key ? var.kms_key_arn == null : can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:(key|alias)/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be the ARN of a KMS key or alias, or null when use_service_managed_key is true."
  }
}

variable "use_service_managed_key" {
  type        = bool
  description = "true encrypts the objects with the key managed by S3 (AES256) instead of a customer managed key."
  default     = false
  nullable    = false
}

variable "bucket_name" {
  type        = string
  description = "Full bucket name used instead of the built one; null builds it. Changing it on an existing bucket replaces the bucket."
  default     = null

  validation {
    condition     = var.bucket_name == null ? true : can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "bucket_name must be null or 3 to 63 lowercase letters, digits, dots and hyphens."
  }
}

variable "lifecycle_rules" {
  type = list(object({
    id                                     = string
    prefix                                 = optional(string)
    expiration_days                        = optional(number)
    noncurrent_version_expiration_days     = optional(number)
    abort_incomplete_multipart_upload_days = optional(number)
  }))
  description = "Lifecycle rules; a rule without prefix applies to every object. By default no object or version expires."
  default     = []

  validation {
    condition = alltrue([for r in var.lifecycle_rules : anytrue([
      r.expiration_days != null,
      r.noncurrent_version_expiration_days != null,
      r.abort_incomplete_multipart_upload_days != null,
    ])])
    error_message = "every lifecycle_rules entry needs at least one of the three day values."
  }

  validation {
    condition     = length(distinct([for r in var.lifecycle_rules : r.id])) == length(var.lifecycle_rules)
    error_message = "lifecycle_rules ids must be unique."
  }
}

variable "eventbridge_notifications" {
  type        = bool
  description = "Send the object events of the bucket to EventBridge."
  default     = false
}

variable "force_destroy" {
  type        = bool
  description = "Delete every object and version when the bucket is destroyed (data loss); only for environments that are thrown away."
  default     = false
}

variable "policy_statements" {
  type = list(object({
    sid        = string
    effect     = optional(string, "Allow")
    principals = map(list(string))
    actions    = list(string)
    resources  = optional(list(string))
    condition  = optional(map(map(list(string))), {})
  }))
  description = "Statements added after the TLS-only deny. principals is keyed by type (AWS, Service); without resources a statement covers the bucket and its objects."
  default     = []

  validation {
    condition     = alltrue([for s in var.policy_statements : contains(["Allow", "Deny"], s.effect)])
    error_message = "effect must be Allow or Deny."
  }

  validation {
    condition     = alltrue([for s in var.policy_statements : s.effect != "Deny" || (length(s.condition) > 0 && alltrue([for pairs in values(s.condition) : length(pairs) > 0]))])
    error_message = "a Deny statement needs a condition, so that it can never lock every principal out."
  }
}
