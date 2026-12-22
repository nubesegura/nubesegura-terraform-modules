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

  # IAM refuses a statement without principals: the conditioned statement goes away only when the option emptied it.
  producer_statements = var.allow_events_without_source_account && length(local.conditioned_producers) == 0 ? [] : [{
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
  # resources, the service producers of this account and, only when asked for, EventBridge without a source condition.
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
        Condition = { StringEquals = merge({ "kms:ViaService" = local.via_services }, local.caller_account) }
      },
      {
        Sid       = "KeyGrantsForAwsResources"
        Effect    = "Allow"
        Principal = { AWS = local.account_root }
        Action    = "kms:CreateGrant"
        Resource  = "*"
        Condition = {
          StringEquals = merge({ "kms:ViaService" = local.grant_via_services }, local.caller_account)
          Bool         = { "kms:GrantIsForAWSResource" = "true" }
        }
      },
    ], local.producer_statements, local.events_statements)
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
