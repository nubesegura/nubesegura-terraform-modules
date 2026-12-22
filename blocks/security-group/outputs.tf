output "security_group_id" {
  description = "Group id."
  value       = aws_security_group.this.id
}

output "security_group_name" {
  description = "Group name."
  value       = aws_security_group.this.name
}

output "ingress_rule_ids" {
  description = "Inbound rule ids by key."
  value       = { for k, r in aws_vpc_security_group_ingress_rule.this : k => r.security_group_rule_id }
}

output "egress_rule_ids" {
  description = "Outbound rule ids by key."
  value       = { for k, r in aws_vpc_security_group_egress_rule.this : k => r.security_group_rule_id }
}
