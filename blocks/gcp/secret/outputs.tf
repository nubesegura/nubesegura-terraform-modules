output "secret_id" {
  description = "Short name of the secret."
  value       = google_secret_manager_secret.this.secret_id
}

output "secret_name" {
  description = "Full resource name, projects/<project>/secrets/<secret>."
  value       = google_secret_manager_secret.this.id
}
