output "function_statements" {
  description = "Policy statements of the NAT function, in the shape of the statements input of lambda-function."
  value       = local.function_statements
}

output "nat_gateway_name" {
  description = "Name tag that the function must put on the NAT gateway."
  value       = local.nat_gateway_name
}

output "schedule_names" {
  description = "Schedule names by action (on, off)."
  value       = { for k, s in aws_scheduler_schedule.this : k => s.name }
}

output "schedule_arns" {
  description = "Schedule ARNs by action (on, off)."
  value       = { for k, s in aws_scheduler_schedule.this : k => s.arn }
}

output "schedule_role_arn" {
  description = "ARN of the role that the schedules assume."
  value       = aws_iam_role.schedules.arn
}
