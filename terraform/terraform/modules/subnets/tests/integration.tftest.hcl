provider "aws" {
  region = "ap-southeast-3"
}

variables {
  name_prefix = "g8-pp-test-${formatdate("YYYYMMDDhhmmss", timestamp())}"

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

  tags = {
    Environment = "test"
    Project     = "planpal"
  }
}

run "subnets_provisioned" {
  command = apply

  assert {
    condition     = alltrue([for k, v in output.public_subnet_ids : can(regex("^subnet-", v))])
    error_message = "Every public_subnet_ids value should be a valid subnet ID"
  }

  assert {
    condition     = alltrue([for k, v in output.private_subnet_ids : can(regex("^subnet-", v))])
    error_message = "Every private_subnet_ids value should be a valid subnet ID"
  }
}

run "subnets_in_correct_azs" {
  command = apply

  assert {
    condition     = output.public_subnets["a"].availability_zone == "ap-southeast-3a"
    error_message = "Public subnet 'a' should be applied into ap-southeast-3a"
  }

  assert {
    condition     = output.private_subnets["b"].availability_zone == "ap-southeast-3b"
    error_message = "Private subnet 'b' should be applied into ap-southeast-3b"
  }
}

run "route_tables_and_associations_exist" {
  command = apply

  assert {
    condition     = can(regex("^rtb-", output.public_route_table_id))
    error_message = "public_route_table_id should be a valid route table ID"
  }

  assert {
    condition     = can(regex("^rtb-", output.private_route_table_id))
    error_message = "private_route_table_id should be a valid route table ID"
  }

  assert {
    condition     = length(aws_route_table_association.public) == length(var.public_subnets)
    error_message = "Each public subnet should have a route table association"
  }
}

run "s3_endpoint_provisioned_by_default" {
  command = apply

  assert {
    condition     = can(regex("^vpce-", output.s3_vpc_endpoint_id))
    error_message = "s3_vpc_endpoint_id should be a valid VPC endpoint ID"
  }
}
