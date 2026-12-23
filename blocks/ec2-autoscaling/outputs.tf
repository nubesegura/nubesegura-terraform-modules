# The group and hook names come from the inputs, not from the resources: a role and the user data can use them
# before the group exists, without a cycle.
output "group_name" {
  description = "Name of the Auto Scaling group, known before it exists."
  value       = local.group_name
}

output "group_arn" {
  description = "ARN of the Auto Scaling group."
  value       = aws_autoscaling_group.this.arn
}

output "launch_template_id" {
  description = "Id of the launch template."
  value       = aws_launch_template.this.id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template: the desired configuration of a refresh."
  value       = aws_launch_template.this.latest_version
}

output "launch_hook_name" {
  description = "Name of the launch lifecycle hook, known before the group exists."
  value       = local.launch_hook_name
}

output "termination_hook_name" {
  description = "Name of the termination lifecycle hook; null without one."
  value       = local.termination_hook_name
}

output "effective_settings" {
  description = "Settings the group was configured with (read by the unit tests of the components)."
  value = {
    health_check_type     = aws_autoscaling_group.this.health_check_type
    min_size              = aws_autoscaling_group.this.min_size
    max_size              = aws_autoscaling_group.this.max_size
    cpu_credits           = var.cpu_credits
    termination_hook      = var.termination_hook != null
    target_tracking_names = [for p in aws_autoscaling_policy.target_tracking : p.name]
  }
}
