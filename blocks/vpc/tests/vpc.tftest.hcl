mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-2" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-2c", "us-east-2a", "us-east-2b"] }
  }
}

variables {
  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "app"
  cidr_block  = "10.20.0.0/16"
}

run "network" {
  command = apply

  assert {
    condition     = aws_vpc.this.enable_dns_support && aws_vpc.this.enable_dns_hostnames && aws_vpc.this.tags.Name == "vpc-useast2-demo-app-dev"
    error_message = "VPC with DNS and its Name tag"
  }
  assert {
    condition     = [for s in concat(values(aws_subnet.public), values(aws_subnet.private)) : s.cidr_block] == ["10.20.1.0/24", "10.20.2.0/24", "10.20.11.0/24", "10.20.12.0/24"]
    error_message = "subnet CIDRs from newbits and netnums"
  }
  assert {
    condition     = [for s in values(aws_subnet.private) : s.availability_zone] == ["us-east-2a", "us-east-2b"] && alltrue([for s in concat(values(aws_subnet.public), values(aws_subnet.private)) : !s.map_public_ip_on_launch])
    error_message = "two zones, no public address on launch"
  }
  assert {
    condition     = aws_subnet.public["a"].tags.Name == "snet-useast2-demo-app-public-a-dev" && aws_route_table.private.tags.Name == "rtb-useast2-demo-app-private-dev"
    error_message = "Name tags by formula"
  }
  assert {
    condition     = length(aws_route_table.private.route) == 0 && length(aws_route_table.public.route) == 0
    error_message = "no inline routes"
  }
  assert {
    condition     = aws_route.public_default.gateway_id == aws_internet_gateway.this.id && aws_route.public_default.destination_cidr_block == "0.0.0.0/0"
    error_message = "public default route"
  }
  assert {
    condition     = aws_vpc_endpoint.s3.service_name == "com.amazonaws.us-east-2.s3" && aws_vpc_endpoint.s3.route_table_ids == toset([aws_route_table.private.id])
    error_message = "S3 gateway endpoint on the private table only"
  }
  assert {
    condition     = length(aws_default_security_group.this.ingress) == 0 && length(aws_default_security_group.this.egress) == 0
    error_message = "default group without rules"
  }
  assert {
    condition     = length(aws_eip.nat) == 0 && output.nat_eip_allocation_id == null
    error_message = "no Elastic IP by default"
  }
}

run "nat_address_on_request" {
  command = plan

  variables {
    create_nat_eip = true
    descriptor     = null
  }

  assert {
    condition     = length(aws_eip.nat) == 1 && aws_eip.nat[0].tags.Name == "eip-useast2-demo-nat-dev"
    error_message = "one Elastic IP; the descriptor is optional"
  }
}
