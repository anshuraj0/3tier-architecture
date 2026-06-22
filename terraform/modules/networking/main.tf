terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -------------------------------------------------------------------
# VPC
# -------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.tags, { Name = "${local.pfx}-vpc" })
}

# -------------------------------------------------------------------
# Internet Gateway
# -------------------------------------------------------------------
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${local.pfx}-igw" })
}

# -------------------------------------------------------------------
# Public subnets  (one per AZ)
# -------------------------------------------------------------------
resource "aws_subnet" "public" {
  for_each = { for idx, az in var.availability_zones : az => {
    az   = az
    cidr = var.public_subnet_cidrs[idx]
  } }

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false

  tags = merge(local.tags, {
    Name = "${local.pfx}-public-${each.key}"
    Tier = "public"
  })
}

# -------------------------------------------------------------------
# Private / application subnets  (one per AZ)
# -------------------------------------------------------------------
resource "aws_subnet" "private" {
  for_each = { for idx, az in var.availability_zones : az => {
    az   = az
    cidr = var.private_subnet_cidrs[idx]
  } }

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(local.tags, {
    Name = "${local.pfx}-private-${each.key}"
    Tier = "private"
  })
}

# -------------------------------------------------------------------
# Data subnets  (one per AZ) - no internet route, fully isolated
# -------------------------------------------------------------------
resource "aws_subnet" "data" {
  for_each = { for idx, az in var.availability_zones : az => {
    az   = az
    cidr = var.data_subnet_cidrs[idx]
  } }

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(local.tags, {
    Name = "${local.pfx}-data-${each.key}"
    Tier = "data"
  })
}

# -------------------------------------------------------------------
# Elastic IPs + NAT Gateways
# single_nat_gateway = true  → one NAT GW (cost saving for non-prod)
# single_nat_gateway = false → one per AZ (HA for prod)
# -------------------------------------------------------------------
resource "aws_eip" "nat" {
  for_each = var.single_nat_gateway ? { (var.availability_zones[0]) = var.availability_zones[0] } : {
    for az in var.availability_zones : az => az
  }

  domain = "vpc"
  tags   = merge(local.tags, { Name = "${local.pfx}-nat-eip-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = aws_eip.nat

  allocation_id = each.value.id
  subnet_id     = aws_subnet.public[each.key].id

  tags = merge(local.tags, { Name = "${local.pfx}-nat-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

# -------------------------------------------------------------------
# Route tables
# -------------------------------------------------------------------

# Public - internet traffic via IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${local.pfx}-rt-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Private - outbound via NAT GW
resource "aws_route_table" "private" {
  for_each = aws_subnet.private
  vpc_id   = aws_vpc.this.id
  tags     = merge(local.tags, { Name = "${local.pfx}-rt-private-${each.key}" })
}

resource "aws_route" "private_nat" {
  for_each = aws_route_table.private

  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id = var.single_nat_gateway ? (
    aws_nat_gateway.this[var.availability_zones[0]].id
  ) : aws_nat_gateway.this[each.key].id
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}

# Data - no internet route; completely isolated
resource "aws_route_table" "data" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${local.pfx}-rt-data" })
}

resource "aws_route_table_association" "data" {
  for_each       = aws_subnet.data
  subnet_id      = each.value.id
  route_table_id = aws_route_table.data.id
}
