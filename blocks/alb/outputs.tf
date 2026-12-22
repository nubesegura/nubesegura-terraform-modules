output "arn" {
  description = "ARN of the load balancer."
  value       = aws_lb.this.arn
}

output "dns_name" {
  description = "DNS name of the load balancer."
  value       = aws_lb.this.dns_name
}

output "zone_id" {
  description = "Hosted zone id of the load balancer, for an alias record."
  value       = aws_lb.this.zone_id
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener."
  value       = aws_lb_listener.https.arn
}

output "arn_suffix" {
  description = "Value of the LoadBalancer dimension of the CloudWatch metrics."
  value       = aws_lb.this.arn_suffix
}

# A service or a scaling group can only use a group that a listener already references.
output "target_group_arns" {
  description = "Target group ARNs by key, available once the listeners and rules exist."
  value       = { for k, g in aws_lb_target_group.this : k => g.arn }
  depends_on  = [aws_lb_listener.https, aws_lb_listener.http, aws_lb_listener_rule.this]
}

output "target_group_arn_suffixes" {
  description = "Value of the TargetGroup dimension of the CloudWatch metrics, by key."
  value       = { for k, g in aws_lb_target_group.this : k => g.arn_suffix }
}
