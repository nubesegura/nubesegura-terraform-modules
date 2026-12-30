variable "context" {
  type        = string
  description = "Functional context shared by every resource of the workload (naming segment)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,15}$", var.context))
    error_message = "context must be 2 to 16 lowercase letters or digits and start with a letter."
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

variable "location" {
  type        = string
  description = "Region that stores the secret. It cannot change later."

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", var.location))
    error_message = "location must be a region, for example us-central1."
  }
}

variable "kms_key_id" {
  type        = string
  description = "Key that encrypts the secret, in the same region; the Secret Manager service agent needs its use. null encrypts with a key managed by Google."
  default     = null

  validation {
    condition     = var.kms_key_id == null ? true : can(regex("^projects/[^/]+/locations/[^/]+/keyRings/[^/]+/cryptoKeys/[^/]+$", var.kms_key_id))
    error_message = "kms_key_id must be null or projects/<project>/locations/<location>/keyRings/<ring>/cryptoKeys/<key>."
  }
}

variable "secret_value" {
  type        = string
  description = "Value written through a write-only argument, never kept in the plan or the state. Written only when secret_value_version is set."
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "secret_value_version" {
  type        = number
  description = "Version of secret_value; null leaves the value unmanaged. Changing it adds a new version with the current secret_value and retires the previous one."
  default     = null

  validation {
    condition     = var.secret_value_version == null ? true : var.secret_value_version >= 1 && floor(var.secret_value_version) == var.secret_value_version
    error_message = "secret_value_version must be null or a whole number of 1 or more."
  }

  validation {
    condition     = var.secret_value_version == null || var.secret_value != null
    error_message = "secret_value_version needs secret_value."
  }
}

variable "accessors" {
  type        = map(string)
  description = "Identities that read the value, as a map from a fixed label to the member."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([for m in values(var.accessors) :
      can(regex("^((serviceAccount|user|group):[^ @]+@[^ @]+|serviceAccount:[^ ]+[.]svc[.]id[.]goog\\[[^ /]+/[^ /]+\\]|principal(Set)?://iam[.]googleapis[.]com/[^ ]+)$", m)) && !endswith(m, "/*") && !strcontains(m, "/kubernetes.cluster/")
    ])
    error_message = "Each member must be one account, group or federated principal; allUsers, allAuthenticatedUsers, whole identity pools and whole clusters are refused."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Stop Terraform from deleting the secret. false relaxes it; apply that change before the destroy. A deleted secret cannot be recovered."
  default     = true
  nullable    = false
}
