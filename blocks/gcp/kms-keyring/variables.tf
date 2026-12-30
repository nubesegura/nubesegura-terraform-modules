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
  description = "Optional kebab-case naming segment placed before the environment; null for none."
  default     = null

  validation {
    condition     = var.descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be null or lowercase kebab-case."
  }
}

variable "location" {
  type        = string
  description = "Region of the key ring; it must be the region of the data that the keys encrypt. It cannot change later."

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]+$", var.location))
    error_message = "location must be a region, for example us-central1."
  }
}

variable "keys" {
  type = map(object({
    rotation_days        = optional(number, 90)
    protection_level     = optional(string, "SOFTWARE")
    encrypter_decrypters = optional(map(string), {})
  }))
  description = "Keys of the ring by name. encrypter_decrypters are the only identities that use the key, usually the service agents of the services that encrypt with it: a map from a fixed label to the member."
  nullable    = false

  validation {
    condition     = length(var.keys) > 0 && alltrue([for name in keys(var.keys) : can(regex("^[a-z][a-z0-9-]{0,62}$", name))])
    error_message = "keys needs at least one key, each with a lowercase kebab-case name of up to 63 characters."
  }

  validation {
    condition     = alltrue([for k in var.keys : k.rotation_days >= 1 && k.rotation_days <= 90 && floor(k.rotation_days) == k.rotation_days])
    error_message = "rotation_days must be a whole number from 1 to 90."
  }

  validation {
    condition     = alltrue([for k in var.keys : contains(["SOFTWARE", "HSM"], k.protection_level)])
    error_message = "protection_level must be SOFTWARE or HSM."
  }

  validation {
    condition = alltrue(flatten([for k in var.keys : [for m in values(k.encrypter_decrypters) :
      can(regex("^((serviceAccount|user|group):[^ @]+@[^ @]+|serviceAccount:[^ ]+[.]svc[.]id[.]goog\\[[^ /]+/[^ /]+\\]|principal(Set)?://iam[.]googleapis[.]com/[^ ]+)$", m)) && !endswith(m, "/*") && !strcontains(m, "/kubernetes.cluster/")
    ]]))
    error_message = "Each member must be one account, group or federated principal; allUsers, allAuthenticatedUsers, whole identity pools and whole clusters are refused."
  }
}

variable "admins" {
  type        = map(string)
  description = "Identities that administer the keys of the ring, as a map from a fixed label to the member. The role does not encrypt or decrypt, but its holder can grant that right."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([for m in values(var.admins) :
      can(regex("^((serviceAccount|user|group):[^ @]+@[^ @]+|serviceAccount:[^ ]+[.]svc[.]id[.]goog\\[[^ /]+/[^ /]+\\]|principal(Set)?://iam[.]googleapis[.]com/[^ ]+)$", m)) && !endswith(m, "/*") && !strcontains(m, "/kubernetes.cluster/")
    ])
    error_message = "Each member must be one account, group or federated principal; allUsers, allAuthenticatedUsers, whole identity pools and whole clusters are refused."
  }
}
