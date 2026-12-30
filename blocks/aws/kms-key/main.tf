data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  key_name     = join("-", compact(["kms", var.region_code, var.context, var.alias_descriptor, var.env_type]))
  alias_name   = "alias/${local.key_name}"
  account_root = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"
  via_services = [for s in var.via_services : "${s}.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"]
  grant_via_services = var.grant_via_services == null ? local.via_services : [
    for s in var.grant_via_services : "${s}.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"
  ]

  caller_account = var.restrict_to_caller_account ? { "kms:CallerAccount" = data.aws_caller_identity.current.account_id } : {}

  # EventBridge cannot deliver to an encrypted topic when its key statement has a source condition, so with the option
  # on its principal leaves the conditioned statement for one of its own.
  events_service = "events.${data.aws_partition.current.dns_suffix}"
  conditioned_producers = [
    for s in var.service_producers : s if !(var.allow_events_without_source_account && s == local.events_service)
  ]
  producer_actions = ["kms:Decrypt", "kms:GenerateDataKey*"]

  # Optional parts of the policy; all of them are empty while their inputs are unset.
  usage_principals = { for operator, patterns in { ArnLike = var.usage_principal_arn_patterns } : operator => { "aws:PrincipalArn" = patterns } if patterns != null }
  grant_principals = { for operator, patterns in { ArnLike = var.grant_principal_arn_patterns } : operator => { "aws:PrincipalArn" = patterns } if patterns != null }

  log_statements = [for patterns in [var.log_group_arn_patterns] : {
    Sid       = "CloudWatchLogsService"
    Effect    = "Allow"
    Principal = { Service = "logs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}" }
    Action    = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    Resource  = "*"
    Condition = { ArnLike = { "kms:EncryptionContext:aws:logs:arn" = patterns } }
  } if length(patterns) > 0]

  account_statements = [for s in var.account_statements : {
    Sid       = s.sid
    Effect    = "Allow"
    Principal = { AWS = local.account_root }
    Action    = s.actions
    Resource  = "*"
    Condition = s.condition
  }]

  # Two statements, because the conditions of one statement must all match.
  deny_grant_conditions = {
    DenyDirectGrants             = { BoolIfExists = { "kms:GrantIsForAWSResource" = "false" } }
    DenyGrantsOutsideViaServices = { StringNotEqualsIfExists = { "kms:ViaService" = local.grant_via_services } }
  }
  deny_statements = [for sid, condition in local.deny_grant_conditions : {
    Sid       = sid
    Effect    = "Deny"
    Principal = "*"
    Action    = "kms:CreateGrant"
    Resource  = "*"
    Condition = condition
  } if var.deny_direct_grants]

  # Needed to really limit grants: kms:Create* of the administration statement includes CreateGrant. Only CreateGrant
  # is denied, so the account keeps managing the key.
  other_principal_statements = [for patterns in [var.grant_principal_arn_patterns] : {
    Sid       = "DenyGrantsByOtherPrincipals"
    Effect    = "Deny"
    Principal = "*"
    Action    = "kms:CreateGrant"
    Resource  = "*"
    Condition = { ArnNotLike = { "aws:PrincipalArn" = patterns } }
  } if var.deny_grants_by_other_principals]

  # The general usage and grant statements; the statements of the caller replace them.
  general_statements = [for s in [
    {
      Sid       = "KeyUsageByAccountPrincipals"
      Effect    = "Allow"
      Principal = { AWS = local.account_root }
      Action = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey",
      ]
      Resource  = "*"
      Condition = merge({ StringEquals = merge({ "kms:ViaService" = local.via_services }, local.caller_account) }, local.usage_principals)
    },
    {
      Sid       = "KeyGrantsForAwsResources"
      Effect    = "Allow"
      Principal = { AWS = local.account_root }
      Action    = "kms:CreateGrant"
      Resource  = "*"
      Condition = merge({
        StringEquals = merge({ "kms:ViaService" = local.grant_via_services }, local.caller_account)
        Bool         = { "kms:GrantIsForAWSResource" = "true" }
      }, local.grant_principals)
    },
  ] : s if var.custom_statements == null]

  # A service-linked role has a policy that cannot be edited and holds no KMS action, so the key policy must name it.
  autoscaling_role_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"
  autoscaling_condition = {
    "kms:CallerAccount" = data.aws_caller_identity.current.account_id
    "kms:ViaService"    = "ec2.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"
  }
  autoscaling_statements = [for s in [
    {
      Sid       = "AutoScalingNodeVolumes"
      Effect    = "Allow"
      Principal = { AWS = local.autoscaling_role_arn }
      Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
      Resource  = "*"
      Condition = { StringEquals = local.autoscaling_condition }
    },
    {
      Sid       = "AutoScalingNodeVolumeGrants"
      Effect    = "Allow"
      Principal = { AWS = local.autoscaling_role_arn }
      Action    = "kms:CreateGrant"
      Resource  = "*"
      Condition = { StringEquals = local.autoscaling_condition, Bool = { "kms:GrantIsForAWSResource" = "true" } }
    },
  ] : s if var.allow_autoscaling_node_volumes]

  # One value is written as a string and several as a list, as in a hand-written policy.
  custom_statements = [for s in coalesce(var.custom_statements, []) : {
    Sid    = s.sid
    Effect = "Allow"
    Principal = {
      for kind, principals in { AWS = length(s.service_principals) == 0 ? [local.account_root] : [], Service = s.service_principals } :
      kind => { one = try(principals[0], null), many = principals }[length(principals) == 1 ? "one" : "many"]
      if length(principals) > 0
    }
    Action    = { one = try(s.actions[0], null), many = s.actions }[length(s.actions) == 1 ? "one" : "many"]
    Resource  = "*"
    Condition = { for operator, pairs in s.condition : operator => { for key, values in pairs : key => { one = try(values[0], null), many = values }[length(values) == 1 ? "one" : "many"] } }
  }]

  # IAM refuses a statement without principals: the conditioned statement goes away only when nothing is left in it,
  # because of the EventBridge option or because the caller of custom_statements lists no producer.
  producer_statements = (var.allow_events_without_source_account || var.custom_statements != null) && length(local.conditioned_producers) == 0 ? [] : [{
    Sid       = "AwsServiceProducers"
    Effect    = "Allow"
    Principal = { Service = local.conditioned_producers }
    Action    = local.producer_actions
    Resource  = "*"
    Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
  }]
  events_statements = var.allow_events_without_source_account ? [{
    Sid       = "EventBridgeToEncryptedTopics"
    Effect    = "Allow"
    Principal = { Service = local.events_service }
    Action    = local.producer_actions
    Resource  = "*"
  }] : []

  # Statements, in this order: administration, usage through the services of the workload, grants only for AWS
  # resources, the service producers of this account and, only when asked for, EventBridge without a source condition,
  # the CloudWatch Logs service, the Auto Scaling node volumes, the account statements of the caller and the grant denials. With custom_statements the
  # usage and grant statements are left out and the statements of the caller come before the grant denials.
  key_policy = {
    Version = "2012-10-17"
    Id      = coalesce(var.policy_id, "MainKeyPolicy")
    Statement = concat([
      {
        Sid       = "KeyAdministration"
        Effect    = "Allow"
        Principal = { AWS = local.account_root }
        Action = [
          "kms:Describe*",
          "kms:PutKeyPolicy",
          "kms:Create*",
          "kms:Update*",
          "kms:Enable*",
          "kms:RevokeGrant",
          "kms:List*",
          "kms:Disable*",
          "kms:Get*",
          "kms:Delete*",
          "kms:ScheduleKeyDeletion",
          "kms:CancelKeyDeletion",
          "kms:TagResource",
          "kms:UntagResource",
          "kms:RetireGrant",
          "kms:RotateKeyOnDemand",
        ]
        Resource = "*"
      },
    ], local.general_statements, local.producer_statements, local.events_statements, local.log_statements, local.autoscaling_statements, local.account_statements, local.custom_statements, local.deny_statements, local.other_principal_statements)
  }
}

# The five mandatory tags come from the provider default_tags; the only tag the block can add is Name, on request.
resource "aws_kms_key" "this" {
  description             = var.description
  enable_key_rotation     = true
  deletion_window_in_days = var.deletion_window_days
  policy                  = jsonencode(local.key_policy)
  tags                    = var.name_tag ? { Name = local.key_name } : null
}

resource "aws_kms_alias" "this" {
  name          = local.alias_name
  target_key_id = aws_kms_key.this.key_id
}
