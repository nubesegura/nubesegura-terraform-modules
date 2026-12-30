data "aws_region" "current" {}

# Opt-in zones (local and wavelength zones) are left out. There is no state filter on purpose: an impaired zone must not
# shift the list, because a change of zone replaces the subnet.
data "aws_availability_zones" "this" {
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  stem  = join("-", compact([var.region_code, var.context, var.descriptor]))
  zones = var.availability_zones != null ? var.availability_zones : slice(sort(data.aws_availability_zones.this.names), 0, 2)

  public_subnets  = { a = { zone = 0, netnum = var.public_subnet_netnums[0] }, b = { zone = 1, netnum = var.public_subnet_netnums[1] } }
  private_subnets = { a = { zone = 0, netnum = var.private_subnet_netnums[0] }, b = { zone = 1, netnum = var.private_subnet_netnums[1] } }
}

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "vpc-${local.stem}-${var.env_type}" }
}

# Adopts the group that AWS creates with the VPC and removes its rules; the empty lists also report rules added later.
resource "aws_default_security_group" "this" {
  vpc_id  = aws_vpc.this.id
  ingress = []
  egress  = []
}

resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.this.id
  availability_zone       = local.zones[each.value.zone]
  cidr_block              = cidrsubnet(var.cidr_block, var.subnet_newbits, each.value.netnum)
  map_public_ip_on_launch = false

  tags = merge(var.public_subnet_tags, { Name = "snet-${local.stem}-public-${each.key}-${var.env_type}" })
}

resource "aws_subnet" "private" {
  for_each = local.private_subnets

  vpc_id                  = aws_vpc.this.id
  availability_zone       = local.zones[each.value.zone]
  cidr_block              = cidrsubnet(var.cidr_block, var.subnet_newbits, each.value.netnum)
  map_public_ip_on_launch = false

  tags = merge(var.private_subnet_tags, { Name = "snet-${local.stem}-private-${each.key}-${var.env_type}" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "igw-${local.stem}-${var.env_type}" }
}

# Neither table has inline routes: an inline list would remove the routes that are created outside this state.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "rtb-${local.stem}-public-${var.env_type}" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "rtb-${local.stem}-private-${var.env_type}" }
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = local.public_subnets

  subnet_id      = aws_subnet.public[each.key].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  for_each = local.private_subnets

  subnet_id      = aws_subnet.private[each.key].id
  route_table_id = aws_route_table.private.id
}

# Free gateway endpoint on the private table only, with the default endpoint policy.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]

  tags = { Name = "vpce-${local.stem}-s3-${var.env_type}" }
}

resource "aws_eip" "nat" {
  count = var.create_nat_eip ? 1 : 0

  domain = "vpc"

  tags = { Name = "eip-${local.stem}-nat-${var.env_type}" }

  depends_on = [aws_internet_gateway.this]
}
