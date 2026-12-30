data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  queue_name = "sqs-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"
  # Built from the name of the resource so that dependents wait for the queue and no cycle appears.
  queue_arn      = "arn:${data.aws_partition.current.partition}:sqs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:${aws_sqs_queue.this.name}"
  events_service = "events.${data.aws_partition.current.dns_suffix}"
  alarm_name     = "alrm-${var.region_code}-${var.context}-${var.descriptor}-not-empty-${var.env_type}"

  # SQS managed encryption has no data key to reuse.
  kms_reuse_seconds = var.sqs_managed_encryption ? null : 300

  # Sources allowed by pattern are always limited to this account twice: aws:SourceAccount and the ARN prefix.
  source_arn_prefix = "arn:${data.aws_partition.current.partition}"
  source_arn_scope  = "${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}"
  account_sources = concat(
    var.allow_account_rules ? [{ sid = "AllowEventBridgeRules", service = local.events_service, arn = "${local.source_arn_prefix}:events:${local.source_arn_scope}:rule/*" }] : [],
    var.allow_account_schedules ? [{ sid = "AllowSchedulerSchedules", service = "scheduler.${data.aws_partition.current.dns_suffix}", arn = "${local.source_arn_prefix}:scheduler:${local.source_arn_scope}:schedule/*" }] : [],
  )
  account_statements = [for s in local.account_sources : {
    Sid       = s.sid
    Effect    = "Allow"
    Principal = { Service = s.service }
    Action    = "sqs:SendMessage"
    Resource  = local.queue_arn
    Condition = {
      StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id }
      ArnLike      = { "aws:SourceArn" = s.arn }
    }
  }]

  # Allow statements first (one per rule, in the order given, then the patterns and the buckets), then the TLS-only deny on the queue.
  allow_statements = [for r in var.allow_rules : {
    Sid       = r.sid
    Effect    = "Allow"
    Principal = { Service = local.events_service }
    Action    = "sqs:SendMessage"
    Resource  = local.queue_arn
    Condition = { ArnEquals = { "aws:SourceArn" = r.rule_arn } }
  }]

  # S3 notifications: the listed buckets, and only while they belong to this account.
  bucket_statements = length(var.allow_bucket_arns) == 0 ? [] : [{
    Sid       = "AllowS3BucketNotifications"
    Effect    = "Allow"
    Principal = { Service = "s3.${data.aws_partition.current.dns_suffix}" }
    Action    = "sqs:SendMessage"
    Resource  = local.queue_arn
    Condition = {
      ArnEquals    = { "aws:SourceArn" = var.allow_bucket_arns }
      StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id }
    }
  }]

  deny_statements = [{
    Sid       = "DenyInsecureTransport"
    Effect    = "Deny"
    Principal = "*"
    Action    = "sqs:*"
    Resource  = local.queue_arn
    Condition = { Bool = { "aws:SecureTransport" = "false" } }
  }]

  # The Id key exists only when the caller names one.
  queue_policy = merge(
    {
      Version   = "2012-10-17"
      Statement = concat(local.allow_statements, local.account_statements, local.bucket_statements, local.deny_statements)
    },
    var.policy_id == null ? {} : { Id = var.policy_id },
  )
}

# max_message_size is explicit: the provider default (262144) is lower than the AWS default (1048576) that
# CloudFormation queues keep.
resource "aws_sqs_queue" "this" {
  name                              = local.queue_name
  visibility_timeout_seconds        = var.visibility_timeout
  message_retention_seconds         = var.retention_seconds
  receive_wait_time_seconds         = var.receive_wait_seconds
  max_message_size                  = 1048576
  kms_master_key_id                 = var.kms_key_id
  kms_data_key_reuse_period_seconds = local.kms_reuse_seconds
  sqs_managed_sse_enabled           = var.sqs_managed_encryption ? true : null
  redrive_policy = var.redrive == null ? null : jsonencode({
    deadLetterTargetArn = var.redrive.dlq_arn
    maxReceiveCount     = var.redrive.max_receive_count
  })
}

resource "aws_sqs_queue_policy" "this" {
  queue_url = aws_sqs_queue.this.url
  policy    = jsonencode(local.queue_policy)
}

resource "aws_cloudwatch_metric_alarm" "not_empty" {
  count = var.alarm == null ? 0 : 1

  alarm_name          = local.alarm_name
  alarm_description   = var.alarm.description
  comparison_operator = var.alarm.comparison_operator
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Maximum"
  threshold           = var.alarm.threshold
  treat_missing_data  = "notBreaching"
  dimensions          = { QueueName = aws_sqs_queue.this.name }
  alarm_actions       = [var.alarm.topic_arn]
}
