provider "aws" {
  region = "ap-southeast-3"
}

variables {
  vpc_name = "planpal-test-vpc-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  vpc_cidr = "10.8.0.0/16"

  aws_region = "ap-southeast-3"

  egress_subnet_cidr = "10.8.0.0/28"
  egress_subnet_az   = "a"
  egress_subnet_name = "test-egress-subnet-${formatdate("YYYYMMDDhhmmss", timestamp())}"

  igw_name                = "test-igw-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  nat_eip_name            = "test-nat-eip-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  nat_gateway_name        = "test-nat-${formatdate("YYYYMMDDhhmmss", timestamp())}"
  egress_route_table_name = "test-rt-egress-${formatdate("YYYYMMDDhhmmss", timestamp())}"

  tags = {
    Environment = "test"
    Project     = "planpal"
  }
}

run "creates_vpc" {
  command = apply

  assert {
    condition     = can(regex("^vpc-", output.vpc_id))
    error_message = "vpc_id output should be a valid VPC ID"
  }

  assert {
    condition     = output.vpc_cidr_block == var.vpc_cidr
    error_message = "vpc_cidr_block output should equal var.vpc_cidr"
  }
}

run "internet_gateway_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^igw-", output.internet_gateway_id))
    error_message = "internet_gateway_id should be a valid IGW ID"
  }
}

run "egress_subnet_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^subnet-", output.egress_subnet_id))
    error_message = "egress_subnet_id should be a valid subnet ID"
  }
}

run "nat_gateway_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^nat-", output.nat_gateway_id))
    error_message = "nat_gateway_id should be a valid NAT GW ID"
  }

  assert {
    condition     = can(regex("^eipalloc-", output.nat_eip_id))
    error_message = "nat_eip_id should be a valid EIP allocation ID"
  }
}

run "egress_route_table_provisioned" {
  command = apply

  assert {
    condition     = can(regex("^rtb-", output.egress_route_table_id))
    error_message = "egress_route_table_id should be a valid route table ID"
  }
}
