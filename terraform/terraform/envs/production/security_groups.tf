locals {
  ports = {
    alb_http  = 80
    alb_https = 443
    backend   = var.backend_port
    web       = var.web_port
    rds       = 5432
    redis     = 6379
    nats      = 4222
  }

  vpc_id = data.terraform_remote_state.global.outputs.vpc_id
}

resource "aws_security_group" "alb" {

  name        = "${local.name_prefix}-sg-alb"
  description = "ALB SG -- public HTTP/HTTPS from the internet."
  vpc_id      = local.vpc_id

  ingress {
    description = "HTTP from anywhere"
    from_port   = local.ports.alb_http
    to_port     = local.ports.alb_http
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from anywhere"
    from_port   = local.ports.alb_https
    to_port     = local.ports.alb_https
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound (ALB to instances)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-alb"
    Component = "network"
  }
}

resource "aws_security_group" "backend" {

  name        = "${local.name_prefix}-sg-backend"
  description = "Backend SG -- app port from sg-alb only. Egress: all."
  vpc_id      = local.vpc_id

  ingress {
    description     = "App port from ALB"
    from_port       = local.ports.backend
    to_port         = local.ports.backend
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "All outbound (RDS, Redis, NATS, Secrets, etc.)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-backend"
    Component = "network"
  }
}

resource "aws_security_group" "web" {

  name        = "${local.name_prefix}-sg-web"
  description = "Web SG -- Next.js port from sg-alb only."
  vpc_id      = local.vpc_id

  ingress {
    description     = "Next.js port from ALB"
    from_port       = local.ports.web
    to_port         = local.ports.web
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "All outbound (backend API, package updates, etc.)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-web"
    Component = "network"
  }
}

resource "aws_security_group" "rds" {
  name        = "${local.name_prefix}-sg-rds"
  description = "RDS SG -- Postgres from sg-backend only."
  vpc_id      = local.vpc_id

  ingress {
    description     = "Postgres from backend"
    from_port       = local.ports.rds
    to_port         = local.ports.rds
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-rds"
    Component = "network"
  }

  lifecycle {
    ignore_changes = [ingress]
  }
}

resource "aws_security_group" "redis" {

  name        = "${local.name_prefix}-sg-redis"
  description = "Redis SG -- 6379 from sg-backend only. Egress: all."
  vpc_id      = local.vpc_id

  ingress {
    description     = "Redis from backend"
    from_port       = local.ports.redis
    to_port         = local.ports.redis
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  egress {
    description = "All outbound (package updates, SSM agent, Secrets Manager)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-redis"
    Component = "network"
  }
}

resource "aws_security_group" "nats" {

  name        = "${local.name_prefix}-sg-nats"
  description = "NATS SG -- 4222 client port from sg-backend only. Egress: all."
  vpc_id      = local.vpc_id

  ingress {
    description     = "NATS client port from backend"
    from_port       = local.ports.nats
    to_port         = local.ports.nats
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  ingress {
    description = "NATS cluster gossip between cluster peers (nats-a, nats-b)"
    from_port   = 6222
    to_port     = 6222
    protocol    = "tcp"
    self        = true
  }

  egress {
    description = "All outbound (package updates, SSM agent)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-nats"
    Component = "network"
  }
}
