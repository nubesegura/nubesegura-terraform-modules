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
  description = "Kebab-case descriptor that identifies the account inside the workload (naming segment). The whole name has 30 characters at most."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.descriptor))
    error_message = "descriptor must be lowercase kebab-case."
  }

  validation {
    condition     = length("sa-${var.context}-${var.descriptor}-${var.env_type}") <= 30
    error_message = "the name sa-<context>-<descriptor>-<env_type> exceeds 30 characters; shorten descriptor or context."
  }
}

variable "description" {
  type        = string
  description = "What the account is for, 1 to 256 characters."

  validation {
    condition     = length(trimspace(var.description)) > 0 && length(var.description) <= 256
    error_message = "description must have 1 to 256 characters."
  }
}

variable "iam_members" {
  type = map(object({
    role   = string
    member = string
  }))
  description = "Who can act on this account, by a fixed label: roles/iam.workloadIdentityUser to sign in as it, roles/iam.serviceAccountUser to attach it to a resource, roles/iam.serviceAccountAdmin to administer it (its holder can grant itself the other two)."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for g in var.iam_members : contains(["roles/iam.workloadIdentityUser", "roles/iam.serviceAccountUser", "roles/iam.serviceAccountAdmin"], g.role)])
    error_message = "role must be roles/iam.workloadIdentityUser, roles/iam.serviceAccountUser or roles/iam.serviceAccountAdmin."
  }

  validation {
    condition = alltrue([for g in var.iam_members :
      can(regex("^((serviceAccount|user|group):[^ @]+@[^ @]+|serviceAccount:[^ ]+[.]svc[.]id[.]goog\\[[^ /]+/[^ /]+\\]|principal(Set)?://iam[.]googleapis[.]com/[^ ]+)$", g.member)) && !endswith(g.member, "/*") && !strcontains(g.member, "/kubernetes.cluster/")
    ])
    error_message = "Each member must be one account, group or federated principal; allUsers, allAuthenticatedUsers, whole identity pools and whole clusters are refused."
  }
}

variable "deletion_protection" {
  type        = bool
  description = "Stop Terraform from deleting the account. false relaxes it; apply that change before the destroy. An account created again with the same name is another identity and loses its grants."
  default     = true
  nullable    = false
}
