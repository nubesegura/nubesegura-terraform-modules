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

variable "comment" {
  type        = string
  description = "Comment of the distribution; null for none."
  default     = null
}

variable "allow_missing_aliases" {
  type        = bool
  description = "Accept a distribution without host names, for example while another distribution still holds them."
  default     = false
  nullable    = false
}

variable "aliases" {
  type        = list(string)
  description = "Host names of the distribution, covered by the certificate; empty only with allow_missing_aliases = true."

  validation {
    condition     = length(var.aliases) > 0 || var.allow_missing_aliases
    error_message = "aliases needs at least one host name; without one set allow_missing_aliases = true."
  }
}

variable "certificate_arn" {
  type        = string
  description = "ARN of an issued ACM certificate of us-east-1."

  validation {
    condition     = can(regex("^arn:aws:acm:us-east-1:[0-9]{12}:certificate/.+$", var.certificate_arn))
    error_message = "certificate_arn must be an ACM certificate of us-east-1."
  }
}

variable "origins" {
  type = map(object({
    type                       = string
    domain_name                = string
    access_control_descriptor  = string
    access_control_description = optional(string)
  }))
  description = "Origins keyed by origin id (keep the keys stable): type s3 (regional domain name of a bucket) or function_url (host of a function URL). Each gets its own origin access control."

  validation {
    condition = alltrue([for o in values(var.origins) : contains(["s3", "function_url"], o.type) && can(regex(
      o.type == "s3" ? "^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9][.]s3([.][a-z0-9-]+)?[.]amazonaws[.]com$" : "^[a-z0-9]+[.]lambda-url[.][a-z0-9-]+[.]on[.]aws$",
    o.domain_name))])
    error_message = "each origin is s3 with a bucket domain name, or function_url with a function URL host."
  }

  validation {
    condition     = length(distinct([for o in values(var.origins) : o.access_control_descriptor])) == length(var.origins) && alltrue([for o in values(var.origins) : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", o.access_control_descriptor))])
    error_message = "access_control_descriptor must be lowercase kebab-case and unique."
  }
}

variable "default_origin" {
  type        = string
  description = "Key of the s3 origin that answers every path without a route."

  validation {
    condition     = try(var.origins[var.default_origin].type == "s3", false)
    error_message = "default_origin must be the key of an s3 origin."
  }
}

variable "routes" {
  type        = list(object({ path_pattern = string, origin = string }))
  description = "Path patterns sent to an origin, in order of precedence."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for r in var.routes : length(r.path_pattern) > 0 && contains(keys(var.origins), r.origin)]) && length(distinct([for r in var.routes : r.path_pattern])) == length(var.routes)
    error_message = "each route needs a unique path pattern and a declared origin."
  }
}

variable "content_security_policy" {
  type        = string
  description = "Value of the Content-Security-Policy header."

  validation {
    condition     = length(var.content_security_policy) > 0
    error_message = "content_security_policy must not be empty."
  }
}

variable "headers_comment" {
  type        = string
  description = "Comment of the response headers policy; null for none."
  default     = null
}

variable "custom_response_headers" {
  type = list(object({
    header   = string
    value    = string
    override = optional(bool, false)
  }))
  description = "Response headers added to the policy, for example Permissions-Policy or a fallback Cache-Control. override = false keeps the header of the origin."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for h in var.custom_response_headers : can(regex("^[A-Za-z0-9-]+$", h.header)) && length(h.value) > 0])
    error_message = "each custom response header needs a header name of letters, digits and dashes and a non-empty value."
  }

  validation {
    condition     = length(var.custom_response_headers) <= 10
    error_message = "custom_response_headers takes at most 10 headers, the CloudFront quota of a response headers policy."
  }

  validation {
    condition     = length(distinct([for h in var.custom_response_headers : lower(h.header)])) == length(var.custom_response_headers)
    error_message = "custom response header names must be unique, ignoring case."
  }

  validation {
    condition = alltrue([for h in var.custom_response_headers : !contains(
    ["strict-transport-security", "x-content-type-options", "x-frame-options", "referrer-policy", "content-security-policy"], lower(h.header))])
    error_message = "custom_response_headers cannot set a security header that the block already sets."
  }
}

variable "price_class" {
  type        = string
  description = "PriceClass_100, PriceClass_200 or PriceClass_All."
  default     = "PriceClass_100"
  nullable    = false

  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.price_class)
    error_message = "price_class must be PriceClass_100, PriceClass_200 or PriceClass_All."
  }
}

variable "default_root_object" {
  type        = string
  description = "Object served for the root path."
  default     = "index.html"
  nullable    = false
}

variable "spa_fallback" {
  type        = bool
  description = "Answer 403 and 404 with /index.html and status 200, for single page applications."
  default     = false
  nullable    = false
}

variable "allow_missing_web_acl" {
  type        = bool
  description = "Accept a distribution without a web ACL."
  default     = false
  nullable    = false
}

variable "web_acl_arn" {
  type        = string
  description = "ARN of a WAFv2 web ACL of the global scope; required unless allow_missing_web_acl is true."
  default     = null

  validation {
    condition     = var.web_acl_arn == null ? var.allow_missing_web_acl : can(regex("^arn:aws:wafv2:us-east-1:[0-9]{12}:global/webacl/.+$", var.web_acl_arn))
    error_message = "web_acl_arn must be a global web ACL; without one set allow_missing_web_acl = true."
  }
}

variable "access_log_destination_arn" {
  type        = string
  description = "ARN of an S3 bucket, with an optional prefix, that receives the access logs (standard logging v2); null for no logs."
  default     = null

  validation {
    condition     = var.access_log_destination_arn == null ? true : can(regex("^arn:aws:s3:::[a-z0-9][a-z0-9.-]{1,61}[a-z0-9](/.+)?$", var.access_log_destination_arn))
    error_message = "access_log_destination_arn must be the ARN of an S3 bucket, with an optional prefix."
  }
}

variable "blocked_countries" {
  type        = list(string)
  description = "Two-letter country codes that the distribution refuses; empty for no restriction."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for c in var.blocked_countries : can(regex("^[A-Z]{2}$", c))])
    error_message = "blocked_countries must hold two-letter upper case country codes."
  }
}
