output "address" {
  description = "DNS name of the instance."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Port of the instance."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Name of the initial database."
  value       = aws_db_instance.this.db_name
}

output "identifier" {
  description = "Identifier of the instance."
  value       = aws_db_instance.this.identifier
}

output "master_secret_arn" {
  description = "ARN of the master secret created by RDS."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

# A secret ARN ends in "-" and six random characters that are not part of the name.
output "master_secret_name" {
  description = "Name of the master secret without the random suffix, to match it in event patterns."
  value       = regex(":secret:(.+)-[A-Za-z0-9]{6}$", aws_db_instance.this.master_user_secret[0].secret_arn)[0]
}
