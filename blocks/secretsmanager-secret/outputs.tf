output "secret_arn" {
  description = "Secret ARN; it does not wait for the rotation, so the caller can build the function permission from it."
  value       = aws_secretsmanager_secret.this.arn
}

output "secret_name" {
  description = "Secret name."
  value       = aws_secretsmanager_secret.this.name
}
