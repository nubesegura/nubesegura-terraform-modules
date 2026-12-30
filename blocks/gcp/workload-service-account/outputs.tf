output "account_id" {
  description = "Short name of the account."
  value       = google_service_account.this.account_id
}

output "email" {
  description = "Address of the account."
  value       = google_service_account.this.email
}

output "member" {
  description = "The account as an IAM member, serviceAccount:<address>."
  value       = google_service_account.this.member
}

output "name" {
  description = "Full resource name, projects/<project>/serviceAccounts/<address>; other configurations add their grants on it."
  value       = google_service_account.this.name
}
