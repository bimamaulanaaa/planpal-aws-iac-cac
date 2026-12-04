mock_provider "aws" {}

variables {
  name_prefix = "test-prd-svc"

  vpc = {
    id                  = "vpc-0123456789abcdef0"
    internet_gateway_id = "igw-0123456789abcdef0"
    nat_gateway_id      = "nat-0123456789abcdef0"
  }

  public_subnets = {
    a = { cidr = "10.8.10.0/27", az = "ap-southeast-3a", az_suffix = "3a" }
    b = { cidr = "10.8.10.32/27", az = "ap-southeast-3b", az_suffix = "3b" }
  }

  private_subnets = {
    a = { cidr = "10.8.10.64/26", az = "ap-southeast-3a", az_suffix = "3a" }
    b = { cidr = "10.8.10.128/26", az = "ap-southeast-3b", az_suffix = "3b" }
  }
}

run "creates_one_public_subnet_per_input_entry" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2
    error_message = "Should create one public subnet per entry in public_subnets map"
  }
}

run "creates_one_private_subnet_per_input_entry" {
  command = plan

  assert {
    condition     = length(aws_subnet.private) == 2
    error_message = "Should create one private subnet per entry in private_subnets map"
  }
}

run "subnets_live_in_provided_vpc" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].vpc_id == var.vpc.id
    error_message = "Public subnet should live in the provided VPC"
  }

  assert {
    condition     = aws_subnet.private["a"].vpc_id == var.vpc.id
    error_message = "Private subnet should live in the provided VPC"
  }
}

run "subnet_cidrs_match_input" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].cidr_block == "10.8.10.0/27"
    error_message = "Public subnet 'a' should have the CIDR from input"
  }

  assert {
    condition     = aws_subnet.public["b"].cidr_block == "10.8.10.32/27"
    error_message = "Public subnet 'b' should have the CIDR from input"
  }

  assert {
    condition     = aws_subnet.private["a"].cidr_block == "10.8.10.64/26"
    error_message = "Private subnet 'a' should have the CIDR from input"
  }

  assert {
    condition     = aws_subnet.private["b"].cidr_block == "10.8.10.128/26"
    error_message = "Private subnet 'b' should have the CIDR from input"
  }
}

run "subnet_azs_match_input" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].availability_zone == "ap-southeast-3a"
    error_message = "Public subnet 'a' should be in ap-southeast-3a"
  }

  assert {
    condition     = aws_subnet.public["b"].availability_zone == "ap-southeast-3b"
    error_message = "Public subnet 'b' should be in ap-southeast-3b"
  }

  assert {
    condition     = aws_subnet.private["a"].availability_zone == "ap-southeast-3a"
    error_message = "Private subnet 'a' should be in ap-southeast-3a"
  }
}

run "public_subnets_do_not_auto_assign_public_ips_by_default" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].map_public_ip_on_launch == false
    error_message = "Public subnets should NOT auto-assign public IPs by default"
  }
}

run "public_subnets_can_opt_in_to_public_ip_assignment" {
  command = plan

  variables {
    map_public_ip_on_launch = true
  }

  assert {
    condition     = aws_subnet.public["a"].map_public_ip_on_launch == true
    error_message = "map_public_ip_on_launch = true should propagate to public subnets"
  }
}

run "public_route_table_routes_to_igw" {
  command = plan

  assert {
    condition = anytrue([
      for r in aws_route_table.public.route :
      r.cidr_block == "0.0.0.0/0" && r.gateway_id == var.vpc.internet_gateway_id
    ])
    error_message = "Public route table should have 0.0.0.0/0 → IGW"
  }
}

run "private_route_table_routes_to_nat" {
  command = plan

  assert {
    condition = anytrue([
      for r in aws_route_table.private.route :
      r.cidr_block == "0.0.0.0/0" && r.nat_gateway_id == var.vpc.nat_gateway_id
    ])
    error_message = "Private route table should have 0.0.0.0/0 → NAT"
  }
}

run "one_association_per_subnet" {
  command = plan

  assert {
    condition     = length(aws_route_table_association.public) == 2
    error_message = "Should associate every public subnet with the public route table"
  }

  assert {
    condition     = length(aws_route_table_association.private) == 2
    error_message = "Should associate every private subnet with the private route table"
  }
}

run "s3_endpoint_created_by_default" {
  command = plan

  assert {
    condition     = length(aws_vpc_endpoint.s3) == 1
    error_message = "S3 endpoint should be created by default"
  }
}

run "s3_endpoint_attached_to_private_route_table" {
  command = plan

  assert {
    condition     = length(aws_vpc_endpoint.s3[0].route_table_ids) == 1
    error_message = "S3 endpoint should attach to exactly one route table"
  }
}

run "s3_endpoint_is_gateway_type" {
  command = plan

  assert {
    condition     = aws_vpc_endpoint.s3[0].vpc_endpoint_type == "Gateway"
    error_message = "S3 endpoint should be Gateway type (free, vs Interface which costs $7/mo)"
  }
}

run "s3_endpoint_disabled_by_flag" {
  command = plan

  variables {
    s3_endpoint_enabled = false
  }

  assert {
    condition     = length(aws_vpc_endpoint.s3) == 0
    error_message = "s3_endpoint_enabled = false should skip the endpoint"
  }
}

run "subnet_name_tags_use_az_suffix" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].tags["Name"] == "test-prd-svc-subnet-public-3a"
    error_message = "Public subnet Name tag should follow {name_prefix}-subnet-public-{az_suffix}"
  }

  assert {
    condition     = aws_subnet.private["b"].tags["Name"] == "test-prd-svc-subnet-private-3b"
    error_message = "Private subnet Name tag should follow {name_prefix}-subnet-private-{az_suffix}"
  }
}

run "subnet_tier_tag_set" {
  command = plan

  assert {
    condition     = aws_subnet.public["a"].tags["Tier"] == "public"
    error_message = "Public subnet should have Tier=public tag"
  }

  assert {
    condition     = aws_subnet.private["a"].tags["Tier"] == "private"
    error_message = "Private subnet should have Tier=private tag"
  }
}

run "user_tags_merge_onto_subnets" {
  command = plan

  variables {
    tags = {
      Project = "planpal"
      Env     = "prd"
    }
  }

  assert {
    condition     = aws_subnet.public["a"].tags["Project"] == "planpal"
    error_message = "User tags should merge onto subnet tags"
  }

  assert {
    condition     = aws_subnet.public["a"].tags["Env"] == "prd"
    error_message = "User tags should merge onto subnet tags"
  }

  assert {
    condition     = aws_subnet.public["a"].tags["Component"] == "network"
    error_message = "Default Component=network tag should remain"
  }
}

run "supports_single_az" {
  command = plan

  variables {
    public_subnets = {
      a = { cidr = "10.8.20.0/27", az = "ap-southeast-3a", az_suffix = "3a" }
    }
    private_subnets = {
      a = { cidr = "10.8.20.64/26", az = "ap-southeast-3a", az_suffix = "3a" }
    }
  }

  assert {
    condition     = length(aws_subnet.public) == 1
    error_message = "Should support a 1-AZ deployment"
  }

  assert {
    condition     = length(aws_route_table_association.public) == 1
    error_message = "1 public subnet → 1 association"
  }
}

run "supports_three_az" {
  command = plan

  variables {
    public_subnets = {
      a = { cidr = "10.8.30.0/27", az = "ap-southeast-3a", az_suffix = "3a" }
      b = { cidr = "10.8.30.32/27", az = "ap-southeast-3b", az_suffix = "3b" }
      c = { cidr = "10.8.30.64/27", az = "ap-southeast-3c", az_suffix = "3c" }
    }
    private_subnets = {
      a = { cidr = "10.8.30.96/27", az = "ap-southeast-3a", az_suffix = "3a" }
      b = { cidr = "10.8.30.128/27", az = "ap-southeast-3b", az_suffix = "3b" }
      c = { cidr = "10.8.30.160/27", az = "ap-southeast-3c", az_suffix = "3c" }
    }
  }

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3
    error_message = "Should scale to N AZs based on input map size"
  }
}

run "reject_uppercase_name_prefix" {
  command = plan
  variables { name_prefix = "TEST-PRD-SVC" }
  expect_failures = [var.name_prefix]
}

run "reject_invalid_vpc_id" {
  command = plan

  variables {
    vpc = {
      id                  = "not-a-vpc"
      internet_gateway_id = "igw-0123456789abcdef0"
      nat_gateway_id      = "nat-0123456789abcdef0"
    }
  }

  expect_failures = [var.vpc]
}

run "reject_invalid_igw_id" {
  command = plan

  variables {
    vpc = {
      id                  = "vpc-0123456789abcdef0"
      internet_gateway_id = "wrong-prefix-0123"
      nat_gateway_id      = "nat-0123456789abcdef0"
    }
  }

  expect_failures = [var.vpc]
}

run "reject_invalid_nat_id" {
  command = plan

  variables {
    vpc = {
      id                  = "vpc-0123456789abcdef0"
      internet_gateway_id = "igw-0123456789abcdef0"
      nat_gateway_id      = "ngw-0123456789abcdef0"
    }
  }

  expect_failures = [var.vpc]
}

run "reject_empty_public_subnets" {
  command = plan
  variables { public_subnets = {} }
  expect_failures = [var.public_subnets]
}

run "reject_empty_private_subnets" {
  command = plan
  variables { private_subnets = {} }
  expect_failures = [var.private_subnets]
}
