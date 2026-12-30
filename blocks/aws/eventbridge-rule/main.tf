data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  rule_name = "evr-${var.region_code}-${var.context}-${var.name_descriptor}-${var.env_type}"
  # Built from the name of the resource so that policies of the target and the dead-letter queue can name the
  # rule without a cycle. Rules of the default bus have no bus segment in their ARN.
  bus_segment = var.bus_name == "default" ? "" : "${var.bus_name}/"
  rule_arn    = "arn:${data.aws_partition.current.partition}:events:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:rule/${local.bus_segment}${aws_cloudwatch_event_rule.this.name}"
}

resource "aws_cloudwatch_event_rule" "this" {
  name           = local.rule_name
  description    = var.description
  event_bus_name = var.bus_name
  event_pattern  = var.event_pattern_json != null ? var.event_pattern_json : jsonencode(var.event_pattern)
}

# Without an input transformer the raw event reaches the target; failed deliveries retry and then go to the queue.
resource "aws_cloudwatch_event_target" "this" {
  rule           = aws_cloudwatch_event_rule.this.name
  event_bus_name = var.bus_name
  target_id      = var.target.id
  arn            = var.target.arn
  role_arn       = var.target_role_arn

  dynamic "ecs_target" {
    for_each = var.ecs_target == null ? [] : [var.ecs_target]

    content {
      task_definition_arn     = ecs_target.value.task_definition_arn
      task_count              = ecs_target.value.task_count
      launch_type             = "FARGATE"
      platform_version        = ecs_target.value.platform_version
      propagate_tags          = ecs_target.value.propagate_tags
      enable_ecs_managed_tags = ecs_target.value.enable_ecs_managed_tags
      tags                    = ecs_target.value.tags

      network_configuration {
        subnets          = ecs_target.value.subnet_ids
        security_groups  = ecs_target.value.security_group_ids
        assign_public_ip = ecs_target.value.assign_public_ip
      }
    }
  }

  dynamic "input_transformer" {
    for_each = var.input_transformer == null ? [] : [var.input_transformer]

    content {
      input_paths    = input_transformer.value.input_paths
      input_template = input_transformer.value.input_template
    }
  }

  retry_policy {
    maximum_event_age_in_seconds = var.target.max_age
    maximum_retry_attempts       = var.target.max_retries
  }

  dead_letter_config {
    arn = var.target.dlq_arn
  }
}
