output "service_name" {
  description = "Name of the service, for example for alarm dimensions."
  value       = aws_ecs_service.this.name
}

output "service_arn" {
  description = "ARN of the service."
  value       = aws_ecs_service.this.arn
}
