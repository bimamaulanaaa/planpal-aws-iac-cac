locals {
  default_tags = {
    Component = "network"
  }
  common_tags = merge(local.default_tags, var.tags)
}

data "aws_region" "current" {}

resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = var.vpc.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-subnet-public-${each.value.az_suffix}"
    Tier = "public"
  })
}

resource "aws_subnet" "private" {
  for_each = var.private_subnets

  vpc_id            = var.vpc.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-subnet-private-${each.value.az_suffix}"
    Tier = "private"
  })
}

resource "aws_route_table" "public" {
  vpc_id = var.vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = var.vpc.internet_gateway_id
  }

  tags = merge(local.common_tags, {
    Name      = "${var.name_prefix}-rt-public"
    Component = "network"
  })
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = var.vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = var.vpc.nat_gateway_id
  }

  tags = merge(local.common_tags, {
    Name      = "${var.name_prefix}-rt-private"
    Component = "network"
  })
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

resource "aws_vpc_endpoint" "s3" {
  count = var.s3_endpoint_enabled ? 1 : 0

  vpc_id            = var.vpc.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]

  tags = merge(local.common_tags, {
    Name      = "${var.name_prefix}-vpce-s3"
    Component = "network"
  })
}
