output "vpc_id" {
  description = "VPC id."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet ids, first zone first."
  value       = [aws_subnet.public["a"].id, aws_subnet.public["b"].id]
}

output "private_subnet_ids" {
  description = "Private subnet ids, first zone first."
  value       = [aws_subnet.private["a"].id, aws_subnet.private["b"].id]
}

output "public_route_table_id" {
  description = "Public route table id."
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "Private route table id."
  value       = aws_route_table.private.id
}

output "internet_gateway_id" {
  description = "Internet gateway id."
  value       = aws_internet_gateway.this.id
}

output "s3_endpoint_id" {
  description = "Id of the S3 gateway endpoint."
  value       = aws_vpc_endpoint.s3.id
}

output "nat_eip_allocation_id" {
  description = "Allocation id of the NAT Elastic IP; null without one."
  value       = one(aws_eip.nat[*].allocation_id)
}

output "nat_eip_public_ip" {
  description = "Public address of the NAT Elastic IP; null without one."
  value       = one(aws_eip.nat[*].public_ip)
}
