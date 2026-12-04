resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-sg-alb"
  description = "ALB security group. Public 80/443 ingress, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description = "HTTP from VPN clients (redirected to HTTPS)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [data.terraform_remote_state.global.outputs.vpn_client_cidr]
  }

  ingress {
    description = "HTTPS from VPN clients"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [data.terraform_remote_state.global.outputs.vpn_client_cidr]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-alb"
    Component = "network"
  }, local.tags)
}

resource "aws_security_group" "backend" {
  name        = "${local.name_prefix}-sg-backend"
  description = "Backend API security group. App port from the ALB only, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description     = "App port from ALB"
    from_port       = var.backend_port
    to_port         = var.backend_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-backend"
    Component = "network"
  }, local.tags)
}

resource "aws_security_group" "web" {
  name        = "${local.name_prefix}-sg-web"
  description = "Web frontend security group. App port from the ALB only, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description     = "App port from ALB"
    from_port       = var.web_port
    to_port         = var.web_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-web"
    Component = "network"
  }, local.tags)
}

resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-sg-rds"
  description = "RDS security group. Postgres 5432 from the backend only, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description = "Postgres from backend"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    security_groups = [
      aws_security_group.backend.id,
    ]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-rds"
    Component = "network"
  }, local.tags)
}

resource "aws_security_group" "redis" {
  name        = "${local.name_prefix}-sg-redis"
  description = "Redis security group. 6379 from the backend only, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description     = "Redis from backend"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-redis"
    Component = "network"
  }, local.tags)
}

resource "aws_security_group" "nats" {
  name        = "${local.name_prefix}-sg-nats"
  description = "NATS security group. 4222 from the backend only, all egress."
  vpc_id      = local.vpc_id

  ingress {
    description     = "NATS from backend"
    from_port       = 4222
    to_port         = 4222
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge({
    Name      = "${local.name_prefix}-sg-nats"
    Component = "network"
  }, local.tags)
}
