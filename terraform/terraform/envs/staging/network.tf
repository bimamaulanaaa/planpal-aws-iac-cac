resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = local.vpc_id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = merge({
    Name      = "${local.name_prefix}-subnet-public-${each.value.az_suffix}"
    Component = "network"
    Tier      = "public"
  }, local.tags)
}

resource "aws_subnet" "private" {
  for_each = var.private_subnets

  vpc_id            = local.vpc_id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge({
    Name      = "${local.name_prefix}-subnet-private-${each.value.az_suffix}"
    Component = "network"
    Tier      = "private"
  }, local.tags)
}

resource "aws_route_table" "public" {
  vpc_id = local.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = local.internet_gateway_id
  }

  tags = merge({
    Name      = "${local.name_prefix}-rt-public"
    Component = "network"
  }, local.tags)
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = local.vpc_id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = local.nat_gateway_id
  }

  tags = merge({
    Name      = "${local.name_prefix}-rt-private"
    Component = "network"
  }, local.tags)
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

resource "aws_vpc_endpoint" "s3" {
  count = var.s3_endpoint_enabled ? 1 : 0

  vpc_id            = local.vpc_id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]

  tags = merge({
    Name      = "${local.name_prefix}-vpce-s3"
    Component = "network"
  }, local.tags)
}
