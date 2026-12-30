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

variable "deletion_window_days" {
  type        = number
  description = "Waiting period before a scheduled key deletion takes effect, 7 to 30 days."

  validation {
    condition     = var.deletion_window_days >= 7 && var.deletion_window_days <= 30 && floor(var.deletion_window_days) == var.deletion_window_days
    error_message = "deletion_window_days must be a whole number from 7 to 30."
  }
}

variable "via_services" {
  type        = list(string)
  description = "Short names of the services allowed through kms:ViaService, for example the queue, topic and table services."

  validation {
    condition     = alltrue([for s in var.via_services : can(regex("^[a-z0-9-]+$", s))])
    error_message = "via_services must hold short lowercase service names."
  }
}

variable "service_producers" {
  type        = list(string)
  description = "Service principals that produce encrypted data with the key (for example the events and alarms services)."

  validation {
    condition     = alltrue([for s in var.service_producers : can(regex("^[a-z0-9-]+[.]amazonaws[.]com$", s))])
    error_message = "service_producers must hold service principals."
  }
}

variable "description" {
  type        = string
  description = "Description of the key."

  validation {
    condition     = length(var.description) > 0 && length(var.description) <= 256
    error_message = "description must have 1 to 256 characters."
  }
}

variable "alias_descriptor" {
  type        = string
  description = "Kebab-case naming segment placed before the environment in the alias (and in the Name tag); null for none."
  default     = null

  validation {
    condition     = var.alias_descriptor == null ? true : can(regex("^[a-z][a-z0-9]{0,31}(-[a-z0-9]{1,32})*$", var.alias_descriptor))
    error_message = "alias_descriptor must be null or lowercase kebab-case."
  }
}

variable "policy_id" {
  type        = string
  description = "Id of the key policy; null keeps MainKeyPolicy."
  default     = null

  validation {
    condition     = var.policy_id == null ? true : can(regex("^[A-Za-z0-9-]+$", var.policy_id))
    error_message = "policy_id must be null or letters, digits and hyphens."
  }
}

variable "restrict_to_caller_account" {
  type        = bool
  description = "Add the kms:CallerAccount condition (this account) to the usage and grant statements."
  default     = false
}

variable "grant_via_services" {
  type        = list(string)
  description = "Short names of the services through which grants may be created (kms:ViaService); null uses via_services."
  default     = null

  validation {
    condition     = var.grant_via_services == null ? true : (length(var.grant_via_services) > 0 && alltrue([for s in var.grant_via_services : can(regex("^[a-z0-9-]+$", s))]))
    error_message = "grant_via_services must be null or a non-empty list of short lowercase service names."
  }
}

variable "name_tag" {
  type        = bool
  description = "Set a Name tag on the key with the alias name without the alias/ prefix."
  default     = false
}

variable "allow_events_without_source_account" {
  type        = bool
  description = "Relaxes protection: moves events.amazonaws.com (it must be in service_producers) to its own statement WITHOUT the aws:SourceAccount condition, so the key no longer checks which account the EventBridge request comes from. Needed for EventBridge rules to publish to a topic encrypted with this key: AWS does not support aws:SourceAccount, aws:SourceArn or aws:SourceOrgID in the key policy for that delivery (https://docs.aws.amazon.com/sns/latest/dg/sns-key-management.html)."
  default     = false

  validation {
    condition     = !var.allow_events_without_source_account || anytrue([for s in var.service_producers : startswith(s, "events.")])
    error_message = "allow_events_without_source_account needs the events service principal in service_producers."
  }
}

variable "usage_principal_arn_patterns" {
  type        = list(string)
  description = "IAM ARN patterns (aws:PrincipalArn) of the principals of this account that the usage statement allows through via_services; needs deny_direct_grants. Key administrators can still change the policy. null sets no principal condition."
  default     = null

  validation {
    condition     = var.usage_principal_arn_patterns == null ? true : (length(var.usage_principal_arn_patterns) > 0 && alltrue([for p in var.usage_principal_arn_patterns : can(regex("^arn:aws[a-z-]*:(iam|sts)::[0-9]{12}:.+$", p))]))
    error_message = "usage_principal_arn_patterns must be null or a non-empty list of IAM ARN patterns with an account id."
  }

  validation {
    condition     = var.usage_principal_arn_patterns == null ? true : var.deny_direct_grants
    error_message = "usage_principal_arn_patterns needs deny_direct_grants = true: otherwise a key administrator can grant itself the use of the key."
  }
}

variable "grant_principal_arn_patterns" {
  type        = list(string)
  description = "IAM ARN patterns (aws:PrincipalArn) of the principals of this account that the grant statement allows. Alone it does not stop key administrators from creating grants (kms:Create* includes CreateGrant); see deny_grants_by_other_principals. null sets no principal condition."
  default     = null

  validation {
    condition     = var.grant_principal_arn_patterns == null ? true : (length(var.grant_principal_arn_patterns) > 0 && alltrue([for p in var.grant_principal_arn_patterns : can(regex("^arn:aws[a-z-]*:(iam|sts)::[0-9]{12}:.+$", p))]))
    error_message = "grant_principal_arn_patterns must be null or a non-empty list of IAM ARN patterns with an account id."
  }
}

variable "log_group_arn_patterns" {
  type        = list(string)
  description = "Log group ARN patterns that the CloudWatch Logs service of the Region may encrypt with the key; each entry widens who can use it. Empty adds no statement."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for p in var.log_group_arn_patterns : can(regex("^arn:aws[a-z-]*:logs:[a-z0-9-]+:[0-9]{12}:log-group:.+$", p))])
    error_message = "log_group_arn_patterns must hold log group ARN patterns with a Region and an account id."
  }
}

variable "deny_direct_grants" {
  type        = bool
  description = "Deny grants that are not made for an AWS resource and grants made outside grant_via_services (via_services when null)."
  default     = false
  nullable    = false

  validation {
    condition     = var.deny_direct_grants ? length(var.grant_via_services == null ? var.via_services : var.grant_via_services) > 0 : true
    error_message = "deny_direct_grants needs at least one service in grant_via_services or via_services."
  }
}

variable "account_statements" {
  type        = list(object({ sid = string, actions = list(string), condition = map(map(list(string))) }))
  description = "Extra allow statements for principals of this account, always with a condition and limited to data use actions. Each one widens who can use the key."
  default     = []
  nullable    = false

  validation {
    condition = alltrue([for s in var.account_statements : length(s.actions) > 0 && alltrue([
      for a in s.actions : contains(["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"], a)
    ])])
    error_message = "each account statement needs actions, each exactly one of kms:Encrypt, kms:Decrypt, kms:ReEncrypt*, kms:GenerateDataKey* or kms:DescribeKey."
  }

  validation {
    condition = alltrue([for s in var.account_statements : try(length(s.condition) > 0 && alltrue([
      for pairs in values(s.condition) : length(pairs) > 0 && alltrue([for values_of_key in values(pairs) : length(values_of_key) > 0])
    ]), false)])
    error_message = "each account statement needs a condition with at least one key and value per operator."
  }

  validation {
    condition = (
      length(distinct([for s in var.account_statements : s.sid])) == length(var.account_statements) &&
      alltrue([for s in var.account_statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && !contains([
        "KeyAdministration", "KeyUsageByAccountPrincipals", "KeyGrantsForAwsResources", "AwsServiceProducers",
        "EventBridgeToEncryptedTopics", "CloudWatchLogsService", "DenyDirectGrants", "DenyGrantsOutsideViaServices",
        "DenyGrantsByOtherPrincipals",
      ], s.sid)])
    )
    error_message = "each account statement needs a unique alphanumeric sid that the block does not use."
  }

  validation {
    condition     = !var.allow_autoscaling_node_volumes || !anytrue([for s in var.account_statements : contains(["AutoScalingNodeVolumes", "AutoScalingNodeVolumeGrants"], s.sid)])
    error_message = "with allow_autoscaling_node_volumes, account_statements must not use the sid AutoScalingNodeVolumes or AutoScalingNodeVolumeGrants."
  }
}

variable "deny_grants_by_other_principals" {
  type        = bool
  description = "Deny kms:CreateGrant to every principal that does not match grant_principal_arn_patterns, key administrators included. The patterns must cover every role, service-linked ones too, that creates resources encrypted with the key. With false, key administrators can still create grants."
  default     = false
  nullable    = false

  validation {
    condition     = var.deny_grants_by_other_principals ? var.grant_principal_arn_patterns != null : true
    error_message = "deny_grants_by_other_principals needs grant_principal_arn_patterns."
  }
}

variable "custom_statements" {
  type = list(object({
    sid                = string
    actions            = list(string)
    service_principals = optional(list(string), [])
    condition          = map(map(list(string)))
  }))
  description = "Replaces the general usage and grant statements (KeyUsageByAccountPrincipals, KeyGrantsForAwsResources) with these allow statements; the administration statement always stays. Each one is for the account principals (narrow them with aws:PrincipalArn in condition) or, with service_principals, for those AWS services. null keeps the general statements. With it, via_services must be empty unless deny_direct_grants uses it (grant_via_services unset), and service_producers = [] leaves out the producer statement."
  default     = null

  validation {
    condition     = var.custom_statements == null ? true : length(var.custom_statements) > 0
    error_message = "custom_statements must be null or hold at least one statement."
  }

  validation {
    condition = alltrue([for s in coalesce(var.custom_statements, []) : length(s.actions) > 0 && alltrue([
      for a in s.actions : contains([
        "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:ReEncryptFrom", "kms:ReEncryptTo", "kms:GenerateDataKey",
        "kms:GenerateDataKey*", "kms:GenerateDataKeyWithoutPlaintext", "kms:DescribeKey", "kms:Describe*", "kms:CreateGrant",
      ], a)
    ])])
    error_message = "each custom statement needs actions, all of them data use actions, kms:DescribeKey, kms:Describe* or kms:CreateGrant; kms:* and administration actions are refused."
  }

  validation {
    condition = alltrue([for s in coalesce(var.custom_statements, []) : alltrue([
      for p in s.service_principals : can(regex("^[a-z0-9-]+([.][a-z0-9-]+)*[.]amazonaws[.]com$", p))
    ])])
    error_message = "service_principals must hold AWS service principals, without wildcards."
  }

  validation {
    condition = alltrue([for s in coalesce(var.custom_statements, []) : try(alltrue([
      for pairs in values(s.condition) : length(pairs) > 0 && alltrue([
        for values_of_key in values(pairs) : length(values_of_key) > 0 && alltrue([for value in values_of_key : !can(regex("^[*?]+$", value))])
      ])
      ]) && anytrue([
      for operator in keys(s.condition) : contains(["StringEquals", "StringLike", "ArnEquals", "ArnLike"], trimprefix(operator, "ForAnyValue:"))
    ]), false)])
    error_message = "each custom statement needs a condition with at least one of StringEquals, StringLike, ArnEquals or ArnLike (ForAnyValue: allowed), and no value made only of * or ?."
  }

  validation {
    condition = alltrue([for s in coalesce(var.custom_statements, []) : try(alltrue(flatten([
      for pairs in values(s.condition) : [
        for key, values_of_key in pairs : [for value in values_of_key : can(regex("^arn:aws[a-z-]*:(iam|sts)::[0-9]{12}:.+$", value))]
        if lower(key) == "aws:principalarn"
      ]
    ])), false)])
    error_message = "aws:PrincipalArn in a custom statement must hold IAM ARNs or patterns with an account id."
  }

  validation {
    condition = alltrue(flatten([for s in coalesce(var.custom_statements, []) : [
      for pairs in values(s.condition) : [for key, values_of_key in pairs : !contains(values_of_key, "CreateGrant") if lower(key) == "kms:grantoperations"]
    ]]))
    error_message = "kms:GrantOperations in a custom statement must not list CreateGrant."
  }

  validation {
    condition = alltrue([for s in coalesce(var.custom_statements, []) : !contains(s.actions, "kms:CreateGrant") || anytrue(flatten([
      for operator, pairs in s.condition : [
        for key, values_of_key in pairs :
        (operator == "Bool" && key == "kms:GrantIsForAWSResource" && join(",", values_of_key) == "true") ||
        (contains(["StringEquals", "ForAllValues:StringEquals"], operator) && key == "kms:GrantOperations")
      ]
    ]))])
    error_message = "a custom statement with kms:CreateGrant needs Bool kms:GrantIsForAWSResource = true or kms:GrantOperations."
  }

  validation {
    condition = var.custom_statements == null ? true : (
      length(distinct([for s in var.custom_statements : s.sid])) == length(var.custom_statements) &&
      alltrue([for s in var.custom_statements : can(regex("^[A-Za-z0-9]+$", s.sid)) && !contains(concat([
        "KeyAdministration", "AwsServiceProducers", "EventBridgeToEncryptedTopics", "CloudWatchLogsService",
        "DenyDirectGrants", "DenyGrantsOutsideViaServices", "DenyGrantsByOtherPrincipals",
      ], [for a in var.account_statements : a.sid]), s.sid)])
    )
    error_message = "each custom statement needs a unique alphanumeric sid that neither the block nor account_statements uses."
  }

  validation {
    condition     = !var.allow_autoscaling_node_volumes || !anytrue([for s in coalesce(var.custom_statements, []) : contains(["AutoScalingNodeVolumes", "AutoScalingNodeVolumeGrants"], s.sid)])
    error_message = "with allow_autoscaling_node_volumes, custom_statements must not use the sid AutoScalingNodeVolumes or AutoScalingNodeVolumeGrants."
  }

  # These inputs only shape the statements that are replaced: refusing them avoids a restriction that does nothing.
  validation {
    condition = var.custom_statements == null ? true : (
      var.usage_principal_arn_patterns == null && !var.restrict_to_caller_account &&
      (var.grant_principal_arn_patterns == null || var.deny_grants_by_other_principals) &&
      (length(var.via_services) == 0 || (var.deny_direct_grants && var.grant_via_services == null)) &&
      (var.grant_via_services == null || var.deny_direct_grants)
    )
    error_message = "with custom_statements, the inputs of the general statements have no effect: leave usage_principal_arn_patterns and restrict_to_caller_account unset, set grant_principal_arn_patterns only with deny_grants_by_other_principals, and set grant_via_services only with deny_direct_grants, and leave via_services empty unless deny_direct_grants uses it (grant_via_services unset)."
  }
}

variable "allow_autoscaling_node_volumes" {
  type        = bool
  description = "Widens who can use the key: lets the Auto Scaling service-linked role of this account use it, and create grants for AWS resources, through EC2 only (encrypted volumes of instances in Auto Scaling groups, such as EKS managed nodes). The role must already exist."
  default     = false
  nullable    = false

  validation {
    condition     = var.allow_autoscaling_node_volumes && var.deny_direct_grants ? contains(var.grant_via_services == null ? var.via_services : var.grant_via_services, "ec2") : true
    error_message = "allow_autoscaling_node_volumes with deny_direct_grants needs ec2 in grant_via_services (via_services when null): otherwise the grants of Auto Scaling are denied."
  }

  validation {
    condition = var.allow_autoscaling_node_volumes && var.deny_grants_by_other_principals ? anytrue([
      for p in coalesce(var.grant_principal_arn_patterns, []) :
      can(regex("^${replace(replace(replace(replace(p, ".", "[.]"), "+", "[+]"), "*", ".*"), "?", ".")}$", local.autoscaling_role_arn))
    ]) : true
    error_message = "allow_autoscaling_node_volumes with deny_grants_by_other_principals needs a pattern in grant_principal_arn_patterns that matches the Auto Scaling service-linked role: otherwise its grants are denied."
  }
}
