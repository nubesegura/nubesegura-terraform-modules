data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  stem             = join("-", compact([var.region_code, var.context, var.descriptor]))
  nat_gateway_name = "nat-${local.stem}-${var.env_type}"
  policy_name      = "iamp-${local.stem}-nat-schedules-${var.env_type}"
  account_id       = data.aws_caller_identity.current.account_id
  arn_suffix       = "${data.aws_region.current.region}:${local.account_id}"
  ec2_arn          = "arn:${data.aws_partition.current.partition}:ec2:${local.arn_suffix}"

  # The boundary is never created here (account baseline).
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${local.account_id}:policy/${var.permissions_boundary_name}"

  queue_statements = [
    {
      sid       = "SendFailedSchedulesToDeadLetterQueue"
      actions   = ["sqs:SendMessage"]
      resources = [var.dead_letter_queue_arn]
      condition = {}
    },
    {
      sid       = "UseEnvironmentKeyForQueue"
      actions   = ["kms:GenerateDataKey", "kms:Decrypt"]
      resources = [var.kms_key_arn]
      condition = { StringEquals = { "kms:ViaService" = ["sqs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"] } }
    },
  ]

  # NAT permissions of the function, which the caller creates; the dead-letter queue statements come from the dead_letter
  # input of lambda-function. Nothing here may depend on the function: that would be a cycle.
  function_statements = [
    {
      sid       = "ReadNetworkState"
      actions   = ["ec2:DescribeNatGateways", "ec2:DescribeRouteTables"]
      resources = ["*"]
      condition = {}
    },
    {
      sid       = "UseOwnSubnetAndEipForNatGateway"
      actions   = ["ec2:CreateNatGateway"]
      resources = ["${local.ec2_arn}:subnet/${var.public_subnet_id}", "${local.ec2_arn}:elastic-ip/${var.eip_allocation_id}"]
      condition = {}
    },
    {
      sid       = "CreateTaggedNatGateway"
      actions   = ["ec2:CreateNatGateway"]
      resources = ["${local.ec2_arn}:natgateway/*"]
      condition = { StringEquals = { for k, v in merge(var.nat_gateway_tags, { Name = local.nat_gateway_name }) : "aws:RequestTag/${k}" => [v] } }
    },
    {
      sid       = "TagNatGatewayOnCreate"
      actions   = ["ec2:CreateTags"]
      resources = ["${local.ec2_arn}:natgateway/*"]
      condition = { StringEquals = { "ec2:CreateAction" = ["CreateNatGateway"] } }
    },
    {
      sid       = "DeleteOwnNatGateway"
      actions   = ["ec2:DeleteNatGateway"]
      resources = ["${local.ec2_arn}:natgateway/*"]
      condition = { StringEquals = {
        "aws:ResourceTag/Name"      = [local.nat_gateway_name]
        "aws:ResourceTag/env-type"  = [var.nat_gateway_tags["env-type"]]
        "aws:ResourceTag/repo-name" = [var.nat_gateway_tags["repo-name"]]
      } }
    },
    {
      sid       = "ManagePrivateDefaultRoute"
      actions   = ["ec2:CreateRoute", "ec2:ReplaceRoute", "ec2:DeleteRoute"]
      resources = ["${local.ec2_arn}:route-table/${var.private_route_table_id}"]
      condition = {}
    },
  ]

  role_statements = concat([{
    sid       = "InvokeOnlyTheNatScheduler"
    actions   = ["lambda:InvokeFunction"]
    resources = [var.function_arn]
    condition = {}
  }], local.queue_statements)

  schedules = {
    off = { expression = var.off_schedule, description = "Remove the NAT gateway at night" }
    on  = { expression = var.on_schedule, description = "Create the NAT gateway and the private default route in the morning" }
  }
}

resource "aws_iam_role" "schedules" {
  name                 = "iamr-${local.stem}-nat-schedules-${var.env_type}"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.${data.aws_partition.current.dns_suffix}" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = {
        "aws:SourceAccount" = local.account_id
        "aws:SourceArn"     = "arn:${data.aws_partition.current.partition}:scheduler:${local.arn_suffix}:schedule-group/default"
      } }
    }]
  })
}

resource "aws_iam_role_policy" "schedules" {
  name = local.policy_name
  role = aws_iam_role.schedules.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [for s in local.role_statements : merge(
      {
        Sid      = s.sid
        Effect   = "Allow"
        Action   = { one = try(s.actions[0], null), many = s.actions }[length(s.actions) == 1 ? "one" : "many"]
        Resource = one(s.resources)
      },
      length(s.condition) == 0 ? {} : {
        Condition = { for operator, pairs in s.condition : operator => { for key, values in pairs : key => one(values) } }
      }
    )]
  })
}

resource "aws_scheduler_schedule" "this" {
  for_each = local.schedules

  name                         = "evs-${local.stem}-nat-${each.key}-${var.env_type}"
  description                  = each.value.description
  state                        = var.enabled ? "ENABLED" : "DISABLED"
  schedule_expression          = each.value.expression
  schedule_expression_timezone = var.time_zone

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = var.function_arn
    role_arn = aws_iam_role.schedules.arn
    input    = jsonencode({ action = each.key })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }

    dead_letter_config {
      arn = var.dead_letter_queue_arn
    }
  }

  # The service checks the role when the schedule is created.
  depends_on = [aws_iam_role_policy.schedules]
}
