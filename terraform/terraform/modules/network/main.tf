resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = var.enable_dns_hostnames
  enable_dns_support   = var.enable_dns_support

  tags = merge({
    Name      = var.vpc_name
    Component = "network"
  }, var.tags)
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge({
    Name      = var.igw_name
    Component = "network"
  }, var.tags)
}

resource "aws_subnet" "egress" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.egress_subnet_cidr
  availability_zone       = "${var.aws_region}${var.egress_subnet_az}"
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = merge({
    Name = var.egress_subnet_name
    Tier = var.egress_subnet_tier
  }, var.tags)
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge({
    Name      = var.nat_eip_name
    Component = "network"
  }, var.tags)
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.egress.id

  tags = merge({
    Name      = var.nat_gateway_name
    Component = "network"
  }, var.tags)

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "egress" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = var.egress_route_cidr
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge({
    Name      = var.egress_route_table_name
    Component = "network"
  }, var.tags)
}

resource "aws_route_table_association" "egress" {
  subnet_id      = aws_subnet.egress.id
  route_table_id = aws_route_table.egress.id
}
