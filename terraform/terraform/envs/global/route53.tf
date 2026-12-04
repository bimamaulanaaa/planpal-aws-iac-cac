resource "aws_route53_zone" "public" {
  name = var.public_domain

  tags = {
    Name      = var.public_domain
    Component = "dns"
  }
}

resource "aws_route53_zone" "private" {
  name = var.private_domain

  vpc {
    vpc_id = module.network.vpc_id
  }

  tags = {
    Name      = var.private_domain
    Component = "dns"
  }
}

import {
  to = aws_route53_zone.private
  id = "Z005870210CMWSEQOJLN0"
}
