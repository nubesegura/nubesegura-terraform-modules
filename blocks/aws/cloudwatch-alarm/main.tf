resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = var.alarms

  alarm_name          = "alrm-${var.region_code}-${var.context}-${each.value.descriptor}-${var.env_type}"
  alarm_description   = each.value.description
  comparison_operator = each.value.comparison_operator
  threshold           = each.value.threshold
  evaluation_periods  = each.value.evaluation_periods
  datapoints_to_alarm = each.value.datapoints_to_alarm
  treat_missing_data  = each.value.treat_missing_data

  # Plain metric: all null when the alarm uses metric_queries.
  namespace   = try(each.value.metric.namespace, null)
  metric_name = try(each.value.metric.metric_name, null)
  statistic   = try(each.value.metric.statistic, null)
  period      = try(each.value.metric.period, null)
  dimensions  = try(length(each.value.metric.dimensions) > 0 ? each.value.metric.dimensions : null, null)

  dynamic "metric_query" {
    for_each = each.value.metric_queries == null ? [] : each.value.metric_queries
    content {
      id          = metric_query.value.id
      label       = metric_query.value.label
      return_data = metric_query.value.return_data
      expression  = metric_query.value.expression

      dynamic "metric" {
        for_each = metric_query.value.metric == null ? [] : [metric_query.value.metric]
        content {
          namespace   = metric.value.namespace
          metric_name = metric.value.metric_name
          stat        = metric.value.statistic
          period      = metric.value.period
          dimensions  = length(metric.value.dimensions) > 0 ? metric.value.dimensions : null
        }
      }
    }
  }

  actions_enabled = true
  alarm_actions   = var.alarm_action_arns
  ok_actions      = var.ok_action_arns
}
