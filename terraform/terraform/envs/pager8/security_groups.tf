resource "aws_security_group" "pager8" {
  name        = "${local.name_prefix}-sg-api"
  description = "Pager8 backend SG -- app port from the shared production ALB only. Egress: all."
  vpc_id      = data.terraform_remote_state.global.outputs.vpc_id

  ingress {
    description     = "Pager8 app port from the production ALB"
    from_port       = var.port
    to_port         = var.port
    protocol        = "tcp"
    security_groups = [data.terraform_remote_state.production.outputs.alb_security_group_id]
  }

  egress {
    description = "All outbound (RDS, Secrets Manager, APNs)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${local.name_prefix}-sg-api"
    Component = "network"
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_pager8" {
  security_group_id            = data.terraform_remote_state.production.outputs.rds_security_group_id
  description                  = "Postgres from Pager8 (pager8 env)"
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.pager8.id

  tags = {
    Name      = "${local.name_prefix}-rds-ingress"
    Component = "network"
  }
}
