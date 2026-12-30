data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  api_name            = "appse-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  logs_role_segments  = "${var.region_code}-${var.context}-${coalesce(var.logs_role_descriptor, "${var.descriptor}-logs")}-${var.env_type}"
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  trust_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "appsync.${data.aws_partition.current.dns_suffix}" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
    }]
  })
  client_id_regex = "^(${join("|", var.cognito.allowed_client_ids)})$"

  # The provider does not document the case of the keys of the dns map.
  dns = { for key, value in aws_appsync_api.this.dns : lower(key) => value }
}

resource "aws_iam_role" "logs" {
  name                 = "iamr-${local.logs_role_segments}"
  description          = "Lets the Events API write its own log group"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn
  assume_role_policy   = local.trust_policy
}

# Only Cognito and IAM: there is no API key mode.
resource "aws_appsync_api" "this" {
  name = local.api_name

  event_config {
    auth_provider {
      auth_type = "AMAZON_COGNITO_USER_POOLS"

      cognito_config {
        user_pool_id        = var.cognito.user_pool_id
        aws_region          = data.aws_region.current.region
        app_id_client_regex = local.client_id_regex
      }
    }

    auth_provider {
      auth_type = "AWS_IAM"
    }

    connection_auth_mode {
      auth_type = "AMAZON_COGNITO_USER_POOLS"
    }

    connection_auth_mode {
      auth_type = "AWS_IAM"
    }

    default_publish_auth_mode {
      auth_type = "AWS_IAM"
    }

    default_subscribe_auth_mode {
      auth_type = "AMAZON_COGNITO_USER_POOLS"
    }

    log_config {
      cloudwatch_logs_role_arn = aws_iam_role.logs.arn
      log_level                = "ERROR"
    }
  }
}

# The group is named after the API and created here, so the service never creates one without key and retention.
resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/appsync/apis/${aws_appsync_api.this.api_id}"
  kms_key_id        = var.kms_key_arn
  retention_in_days = var.log_retention_days
}

resource "aws_iam_role_policy" "logs" {
  name = "iamp-${local.logs_role_segments}"
  role = aws_iam_role.logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteOwnLogGroup"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.this.arn}:*"
      },
      {
        Sid       = "UseKeyThroughLogs"
        Effect    = "Allow"
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey*"]
        Resource  = var.kms_key_arn
        Condition = { StringEquals = { "kms:ViaService" = "logs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}" } }
      },
    ]
  })
}

resource "aws_appsync_channel_namespace" "this" {
  for_each = var.namespaces

  api_id        = aws_appsync_api.this.api_id
  name          = each.key
  code_handlers = each.value.code_handlers

  dynamic "publish_auth_mode" {
    for_each = each.value.publish_auth_modes

    content {
      auth_type = publish_auth_mode.value
    }
  }

  dynamic "subscribe_auth_mode" {
    for_each = each.value.subscribe_auth_modes

    content {
      auth_type = subscribe_auth_mode.value
    }
  }

  depends_on = [aws_iam_role_policy.logs]
}
