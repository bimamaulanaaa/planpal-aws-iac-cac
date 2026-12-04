module "network" {
  source = "../../modules/network"

  aws_region = var.aws_region

  vpc_name = "${var.project}-vpc"
  vpc_cidr = var.vpc_cidr

  egress_subnet_cidr = var.egress_subnet_cidr
  egress_subnet_az   = var.egress_subnet_az
  egress_subnet_name = "${var.project}-egress-subnet"

  igw_name                = "${var.project}-igw"
  nat_eip_name            = "${var.project}-nat-eip"
  nat_gateway_name        = "${var.project}-nat"
  egress_route_table_name = "${var.project}-egress-rt"
}

import {
  to = module.network.aws_vpc.this
  id = var.vpc_id
}
