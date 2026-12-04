

resource "aws_subnet" "tooling_public" {
  vpc_id                  = module.network.vpc_id
  cidr_block              = var.tooling_public_subnet_cidr
  availability_zone       = "${var.aws_region}${var.tooling_subnet_az}"
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project}-tooling-public-subnet"
    Tier = "public"
  }
}

resource "aws_subnet" "tooling_private" {
  vpc_id            = module.network.vpc_id
  cidr_block        = var.tooling_private_subnet_cidr
  availability_zone = "${var.aws_region}${var.tooling_subnet_az}"

  tags = {
    Name = "${var.project}-tooling-private-subnet"
    Tier = "private"
  }
}

resource "aws_route_table" "tooling_public" {
  vpc_id = module.network.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = module.network.internet_gateway_id
  }

  tags = {
    Name      = "${var.project}-tooling-public-rt"
    Component = "network"
  }
}

resource "aws_route_table" "tooling_private" {
  vpc_id = module.network.vpc_id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = module.network.nat_gateway_id
  }

  tags = {
    Name      = "${var.project}-tooling-private-rt"
    Component = "network"
  }
}

resource "aws_route_table_association" "tooling_public" {
  subnet_id      = aws_subnet.tooling_public.id
  route_table_id = aws_route_table.tooling_public.id
}

resource "aws_route_table_association" "tooling_private" {
  subnet_id      = aws_subnet.tooling_private.id
  route_table_id = aws_route_table.tooling_private.id
}
