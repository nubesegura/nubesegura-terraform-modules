data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  # The boundary is never created here (account baseline). Its ARN is built from the name, so the deploy role needs no
  # iam:ListPolicies/GetPolicy; a missing policy fails when IAM creates the role.
  boundary_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.permissions_boundary_name}"
  function_name       = "fnc-${var.region_code}-${var.context}-${var.service}-${var.env_type}"
  role_segments       = join("-", compact([var.region_code, var.context, coalesce(var.role_descriptor, var.service), var.role_name_suffix, var.env_type]))
  policy_name         = "iamp-${local.role_segments}"
  log_group_name      = "/aws/lambda/${local.function_name}"
  # CloudFormation returns the log group ARN with the trailing ":*" and the template uses it as is.
  log_group_policy_arn = "arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:${local.log_group_name}:*"

  # Own-log statement, trace statement only with tracing (X-Ray actions have no resource type), then the given ones.
  own_statements = [{
    sid       = "WriteOwnLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = [local.log_group_policy_arn]
    condition = {}
  }]
  trace_statements = var.tracing ? [{
    sid       = "WriteTraces"
    actions   = ["xray:PutTraceSegments", "xray:PutTelemetryRecords"]
    resources = ["*"]
    condition = {}
  }] : []
  # Lambda manages the network interfaces of a function inside a VPC; these actions do not take a resource.
  vpc_statements = var.vpc == null ? [] : [{
    sid = "VpcNetworkInterfaces"
    actions = [
      "ec2:CreateNetworkInterface", "ec2:DescribeNetworkInterfaces", "ec2:DescribeSubnets",
      "ec2:DeleteNetworkInterface", "ec2:AssignPrivateIpAddresses", "ec2:UnassignPrivateIpAddresses",
    ]
    resources = ["*"]
    condition = {}
  }]
  dead_letter_statements = var.dead_letter == null ? [] : [{
    sid       = "SendFailedInvocationsToDeadLetterQueue"
    actions   = ["sqs:SendMessage"]
    resources = [var.dead_letter.queue_arn]
    condition = {}
  }]
  # The key of an encrypted dead-letter queue is used only through SQS.
  dead_letter_key_statements = try(var.dead_letter.kms_key_arn, null) == null ? [] : [{
    sid       = "UseEnvironmentKeyForQueue"
    actions   = ["kms:GenerateDataKey", "kms:Decrypt"]
    resources = [var.dead_letter.kms_key_arn]
    condition = { StringEquals = { "kms:ViaService" = ["sqs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"] } }
  }]
  all_statements = concat(
    local.own_statements, local.trace_statements, var.statements,
    local.vpc_statements, local.dead_letter_statements, local.dead_letter_key_statements,
  )

  # IAM keeps one value as a string and several as a list; the template writes it that way, so the same here.
  policy_statements = [for s in local.all_statements : merge(
    {
      Sid      = s.sid
      Effect   = "Allow"
      Action   = { one = try(s.actions[0], null), many = s.actions }[length(s.actions) == 1 ? "one" : "many"]
      Resource = { one = try(s.resources[0], null), many = s.resources }[length(s.resources) == 1 ? "one" : "many"]
    },
    length(s.condition) == 0 ? {} : {
      Condition = { for operator, pairs in s.condition : operator => { for key, values in pairs : key => { one = try(values[0], null), many = values }[length(values) == 1 ? "one" : "many"] } }
    }
  )]

  alarm_metrics = {
    errors    = { metric = "Errors", label = "Errors" }
    throttles = { metric = "Throttles", label = "Throttles" }
  }
  alarm_subject = var.create_alias ? "on the live alias of" : "of"
}

# The execution role carries the boundary and one inline policy; no managed policy is attached.
resource "aws_iam_role" "this" {
  name                 = "iamr-${local.role_segments}"
  description          = "Execution role of the ${var.service} function (${var.env_type})"
  max_session_duration = 3600
  permissions_boundary = local.boundary_policy_arn

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [merge(
      {
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
        Action    = "sts:AssumeRole"
      },
      var.trust_source_account ? { Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } } } : {},
    )]
  })
}

resource "aws_iam_role_policy" "this" {
  name = local.policy_name
  role = aws_iam_role.this.id

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.policy_statements
  })
}

# The service-managed key is enough for these logs (control CW-07); a caller may pass its own key, which must allow
# the CloudWatch Logs service.
resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = var.log_retention_days
  kms_key_id        = var.log_group_kms_key_arn
}

# The package is a reference to a stored object; source_code_hash is the SHA-256 of that object.
resource "aws_lambda_function" "this" {
  function_name    = local.function_name
  description      = var.description
  role             = aws_iam_role.this.arn
  runtime          = var.runtime
  architectures    = [var.architecture]
  handler          = var.handler
  memory_size      = var.memory_mb
  timeout          = var.timeout_s
  s3_bucket        = var.artifact.bucket
  s3_key           = var.artifact.key
  source_code_hash = var.artifact.sha256_b64
  publish          = var.create_alias
  layers           = var.layers

  tracing_config {
    mode = var.tracing ? "Active" : "PassThrough"
  }

  logging_config {
    log_format = "JSON"
    log_group  = aws_cloudwatch_log_group.this.name
  }

  environment {
    variables = var.environment
  }

  dynamic "vpc_config" {
    for_each = var.vpc == null ? [] : [var.vpc]

    content {
      subnet_ids         = vpc_config.value.subnet_ids
      security_group_ids = vpc_config.value.security_group_ids
    }
  }

  dynamic "dead_letter_config" {
    for_each = var.dead_letter == null ? [] : [var.dead_letter]

    content {
      target_arn = dead_letter_config.value.queue_arn
    }
  }

  depends_on = [aws_iam_role_policy.this]
}

# The alias has no description, as the alias that SAM publishes.
resource "aws_lambda_alias" "live" {
  count = var.create_alias ? 1 : 0

  name             = "live"
  function_name    = aws_lambda_function.this.function_name
  function_version = aws_lambda_function.this.version
}

# v0.1.0 always created the alias.
moved {
  from = aws_lambda_alias.live
  to   = aws_lambda_alias.live[0]
}

resource "aws_lambda_event_source_mapping" "queue" {
  count = var.sqs_source == null ? 0 : 1

  event_source_arn                   = var.sqs_source.queue_arn
  function_name                      = var.create_alias ? aws_lambda_alias.live[0].arn : aws_lambda_function.this.arn
  batch_size                         = var.sqs_source.batch_size
  maximum_batching_window_in_seconds = var.sqs_source.maximum_batching_window_s
  function_response_types            = ["ReportBatchItemFailures"]

  scaling_config {
    maximum_concurrency = var.sqs_source.maximum_concurrency
  }
}

resource "aws_lambda_event_source_mapping" "stream" {
  count = var.stream_source == null ? 0 : 1

  event_source_arn                   = var.stream_source.stream_arn
  function_name                      = var.create_alias ? aws_lambda_alias.live[0].arn : aws_lambda_function.this.arn
  starting_position                  = var.stream_source.starting_position
  batch_size                         = var.stream_source.batch_size
  maximum_batching_window_in_seconds = var.stream_source.maximum_batching_window_s
  maximum_retry_attempts             = var.stream_source.maximum_retry_attempts
  bisect_batch_on_function_error     = var.stream_source.bisect_on_error
  function_response_types            = ["ReportBatchItemFailures"]

  dynamic "filter_criteria" {
    for_each = length(var.stream_source.filter_patterns) == 0 ? [] : [var.stream_source.filter_patterns]

    content {
      dynamic "filter" {
        for_each = filter_criteria.value

        content {
          pattern = filter.value
        }
      }
    }
  }

  dynamic "destination_config" {
    for_each = var.stream_source.failure_queue_arn == null ? [] : [var.stream_source.failure_queue_arn]

    content {
      on_failure {
        destination_arn = destination_config.value
      }
    }
  }

  # The mapping is refused until the role already holds the stream permissions.
  depends_on = [aws_iam_role_policy.this]
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = var.alarms

  alarm_name          = "alrm-${var.region_code}-${var.context}-${var.service}-${each.key}-${var.env_type}"
  alarm_description   = coalesce(each.value.description, "${local.alarm_metrics[each.key].label} ${local.alarm_subject} ${var.service}")
  namespace           = "AWS/Lambda"
  metric_name         = local.alarm_metrics[each.key].metric
  statistic           = "Sum"
  period              = each.value.period
  evaluation_periods  = 1
  threshold           = each.value.threshold
  comparison_operator = each.value.comparison_operator
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_topic_arn]

  dimensions = merge(
    { FunctionName = aws_lambda_function.this.function_name },
    var.create_alias ? { Resource = "${aws_lambda_function.this.function_name}:${aws_lambda_alias.live[0].name}" } : {},
  )
}
