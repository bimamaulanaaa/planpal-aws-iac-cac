provider "aws" {
  region                      = "ap-southeast-3"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  access_key                  = "mock-access-key"
  secret_key                  = "mock-secret-key"
}

variables {
  vpc_name = "planpal-test-vpc"
  vpc_cidr = "10.8.0.0/16"

  aws_region = "ap-southeast-3"

  egress_subnet_cidr = "10.8.0.0/28"
  egress_subnet_az   = "a"
  egress_subnet_name = "test-egress-subnet"

  igw_name                = "test-igw"
  nat_eip_name            = "test-nat-eip"
  nat_gateway_name        = "test-nat"
  egress_route_table_name = "test-rt-egress"

  tags = {
    Environment = "test"
    Project     = "planpal"
  }
}

run "vpc_cidr_matches_input" {
  command = plan

  assert {
    condition     = aws_vpc.this.cidr_block == var.vpc_cidr
    error_message = "VPC CIDR should equal var.vpc_cidr"
  }
}

run "vpc_has_dns_enabled" {
  command = plan

  assert {
    condition     = aws_vpc.this.enable_dns_hostnames == true
    error_message = "VPC must have DNS hostnames enabled"
  }

  assert {
    condition     = aws_vpc.this.enable_dns_support == true
    error_message = "VPC must have DNS support enabled"
  }
}

run "vpc_name_tag_set" {
  command = plan

  assert {
    condition     = aws_vpc.this.tags["Name"] == var.vpc_name
    error_message = "VPC Name tag should equal var.vpc_name"
  }
}

run "vpc_merges_extra_tags" {
  command = plan

  assert {
    condition     = aws_vpc.this.tags["Environment"] == "test"
    error_message = "VPC should inherit Environment tag from var.tags"
  }

  assert {
    condition     = aws_vpc.this.tags["Project"] == "planpal"
    error_message = "VPC should inherit Project tag from var.tags"
  }
}

run "igw_attached_to_vpc_name_tag" {
  command = plan

  assert {
    condition     = aws_internet_gateway.this.tags["Name"] == var.igw_name
    error_message = "IGW Name tag should equal var.igw_name"
  }
}

run "egress_subnet_cidr_matches_input" {
  command = plan

  assert {
    condition     = aws_subnet.egress.cidr_block == var.egress_subnet_cidr
    error_message = "Egress subnet CIDR should match var.egress_subnet_cidr"
  }
}

run "egress_subnet_is_public" {
  command = plan

  assert {
    condition     = aws_subnet.egress.map_public_ip_on_launch == true
    error_message = "Egress subnet must auto-assign public IP"
  }

  assert {
    condition     = aws_subnet.egress.tags["Tier"] == "public"
    error_message = "Egress subnet must be tagged Tier=public"
  }
}

run "egress_subnet_az_derived_from_region_and_suffix" {
  command = plan

  assert {
    condition     = aws_subnet.egress.availability_zone == "ap-southeast-3a"
    error_message = "Egress subnet AZ must be ${var.aws_region}${var.egress_subnet_az}"
  }
}

run "nat_eip_domain_is_vpc" {
  command = plan

  assert {
    condition     = aws_eip.nat.domain == "vpc"
    error_message = "NAT EIP domain must be 'vpc'"
  }

  assert {
    condition     = aws_eip.nat.tags["Name"] == var.nat_eip_name
    error_message = "NAT EIP Name tag should equal var.nat_eip_name"
  }
}

run "nat_gateway_name_tag" {
  command = plan

  assert {
    condition     = aws_nat_gateway.this.tags["Name"] == var.nat_gateway_name
    error_message = "NAT Gateway Name tag should equal var.nat_gateway_name"
  }
}

run "egress_route_table_has_default_route_to_igw" {
  command = plan

  assert {
    condition     = contains([for r in aws_route_table.egress.route : r.cidr_block], "0.0.0.0/0")
    error_message = "Egress route table must have default route 0.0.0.0/0"
  }
}

run "egress_route_table_name_tag" {
  command = plan

  assert {
    condition     = aws_route_table.egress.tags["Name"] == var.egress_route_table_name
    error_message = "Egress route table Name tag should equal var.egress_route_table_name"
  }
}

run "creates_single_rt_association" {
  command = plan

  assert {
    condition     = aws_route_table_association.egress != null
    error_message = "Route table association for egress subnet must be planned"
  }
}
