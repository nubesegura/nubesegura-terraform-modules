output "alarm_names" {
  description = "Alarm names by map key."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.this : key => alarm.alarm_name }
}

output "alarm_arns" {
  description = "Alarm ARNs by map key."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.this : key => alarm.arn }
}

output "effective_settings" {
  description = "Settings the alarms were configured with (read by the unit tests of the components)."
  value = {
    alarm_count = length(aws_cloudwatch_metric_alarm.this)
  }
}
