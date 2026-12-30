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
    condition     = can(regex("^[a-z]{2}[a-z0-9]{4,24}$", var.region_code))
    error_message = "region_code must be a region name without dashes, for example uscentral1."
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

variable "project_number" {
  type        = string
  description = "Number of the project, a segment that makes the bucket name unique."

  validation {
    condition     = can(regex("^[0-9]{6,20}$", var.project_number))
    error_message = "project_number must hold only digits."
  }
}

variable "location" {
  type        = string
  description = "Region of the bucket. It cannot change later."

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", var.location))
    error_message = "location must be a region, for example us-central1."
  }
}

variable "kms_key_id" {
  type        = string
  description = "Key that encrypts new objects by default, in the region of the bucket; the Cloud Storage service agent needs its use. null encrypts with a key managed by Google."
  default     = null

  validation {
    condition     = var.kms_key_id == null ? true : can(regex("^projects/[^/]+/locations/[^/]+/keyRings/[^/]+/cryptoKeys/[^/]+$", var.kms_key_id))
    error_message = "kms_key_id must be null or projects/<project>/locations/<location>/keyRings/<ring>/cryptoKeys/<key>."
  }
}

variable "soft_delete_days" {
  type        = number
  description = "Days that a deleted object can be recovered, 7 to 90."
  default     = 30
  nullable    = false

  validation {
    condition     = var.soft_delete_days >= 7 && var.soft_delete_days <= 90 && floor(var.soft_delete_days) == var.soft_delete_days
    error_message = "soft_delete_days must be a whole number from 7 to 90."
  }
}

variable "noncurrent_version_expiration_days" {
  type        = number
  description = "Days before a replaced or deleted version of an object is removed; null keeps every version."
  default     = 90

  validation {
    condition     = var.noncurrent_version_expiration_days == null ? true : var.noncurrent_version_expiration_days >= 1 && floor(var.noncurrent_version_expiration_days) == var.noncurrent_version_expiration_days
    error_message = "noncurrent_version_expiration_days must be null or a whole number of 1 or more."
  }
}

variable "object_expirations" {
  type = list(object({
    days     = number
    prefixes = optional(list(string), [])
  }))
  description = "Rules that delete current objects after a number of days; a rule without prefixes applies to every object. By default no current object expires."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for r in var.object_expirations : r.days >= 1 && floor(r.days) == r.days])
    error_message = "days must be a whole number of 1 or more."
  }
}

variable "iam_members" {
  type = map(object({
    role          = string
    member        = string
    object_prefix = optional(string)
  }))
  description = "Grants on this bucket by a fixed label. object_prefix limits the grant to the objects under it; permissions checked on the bucket, such as listing, do not work through a limited grant."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([for g in var.iam_members :
      can(regex("^((serviceAccount|user|group):[^ @]+@[^ @]+|serviceAccount:[^ ]+[.]svc[.]id[.]goog\\[[^ /]+/[^ /]+\\]|principal(Set)?://iam[.]googleapis[.]com/[^ ]+)$", g.member)) && !endswith(g.member, "/*") && !strcontains(g.member, "/kubernetes.cluster/")
    ])
    error_message = "Each member must be one account, group or federated principal; allUsers, allAuthenticatedUsers, whole identity pools and whole clusters are refused."
  }

  validation {
    condition     = alltrue([for g in var.iam_members : can(regex("^(roles/storage[.][A-Za-z]+|(projects|organizations)/[^/]+/roles/[A-Za-z0-9_.]+)$", g.role))])
    error_message = "role must be a Cloud Storage role or a custom role."
  }

  validation {
    condition     = alltrue([for g in var.iam_members : g.object_prefix == null ? true : can(regex("^[A-Za-z0-9][A-Za-z0-9._/-]*/$", g.object_prefix))])
    error_message = "object_prefix must be null or a path that ends with a slash."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Stop Terraform from deleting the bucket. false relaxes it; apply that change before the destroy."
  default     = true
  nullable    = false
}

variable "force_destroy" {
  type        = bool
  description = "Relaxes protection: delete the objects when the bucket is destroyed. Only for environments that are thrown away."
  default     = false
  nullable    = false

  validation {
    condition     = !(var.force_destroy && var.deletion_protection)
    error_message = "force_destroy needs deletion_protection = false."
  }
}
