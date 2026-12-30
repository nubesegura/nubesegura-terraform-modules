output "policy_names" {
  description = "Display name of each alert policy by descriptor."
  value       = { for key, policy in google_monitoring_alert_policy.this : key => policy.display_name }
}

output "policy_ids" {
  description = "Full resource name of each alert policy by descriptor."
  value       = { for key, policy in google_monitoring_alert_policy.this : key => policy.name }
}
