locals {
  subnet_cidrs = {
    a = "10.21.1.0/24"
    b = "10.21.2.0/24"
  }
}

resource "aws_vpc" "test" {
  cidr_block = "10.21.0.0/16"

  tags = {
    Name      = "${var.name}-vpc"
    Component = "test"
  }
}

resource "aws_internet_gateway" "test" {
  vpc_id = aws_vpc.test.id

  tags = {
    Name      = "${var.name}-igw"
    Component = "test"
  }
}

resource "aws_subnet" "test" {
  for_each = local.subnet_cidrs

  vpc_id                  = aws_vpc.test.id
  cidr_block              = each.value
  availability_zone       = "${var.region}${each.key}"
  map_public_ip_on_launch = true

  tags = {
    Name      = "${var.name}-subnet-${each.key}"
    Component = "test"
  }
}

resource "aws_route_table" "test" {
  vpc_id = aws_vpc.test.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.test.id
  }

  tags = {
    Name      = "${var.name}-rt"
    Component = "test"
  }
}

resource "aws_route_table_association" "test" {
  for_each = aws_subnet.test

  subnet_id      = each.value.id
  route_table_id = aws_route_table.test.id
}

resource "aws_security_group" "test" {
  name        = "${var.name}-sg"
  description = "Throwaway security group for the alb module integration test. An ALB only needs the SG to exist to provision."
  vpc_id      = aws_vpc.test.id

  tags = {
    Name      = "${var.name}-sg"
    Component = "test"
  }
}

resource "aws_lb_target_group" "web" {

  name        = "${var.name}-web"
  port        = 8080
  protocol    = "HTTPS"
  vpc_id      = aws_vpc.test.id
  target_type = "instance"

  health_check {
    protocol = "HTTPS"
    path     = "/"
    matcher  = "200-399"
  }

  tags = {
    Name      = "${var.name}-web"
    Component = "test"
  }
}

resource "aws_lb_target_group" "api" {

  name        = "${var.name}-api"
  port        = 8088
  protocol    = "HTTPS"
  vpc_id      = aws_vpc.test.id
  target_type = "instance"

  health_check {
    protocol = "HTTPS"
    path     = "/health"
    matcher  = "200-299"
  }

  tags = {
    Name      = "${var.name}-api"
    Component = "test"
  }
}

resource "tls_private_key" "test" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "test" {
  private_key_pem = tls_private_key.test.private_key_pem

  subject {
    common_name  = "alb-test.invalid"
    organization = "PlanPal Test"
  }

  validity_period_hours = 24
  allowed_uses          = ["key_encipherment", "digital_signature", "server_auth"]
}

resource "aws_acm_certificate" "test" {
  private_key      = tls_private_key.test.private_key_pem
  certificate_body = tls_self_signed_cert.test.cert_pem

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name      = "${var.name}-cert"
    Component = "test"
  }
}
