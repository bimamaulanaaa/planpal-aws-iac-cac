variable "vpc_name" {
  type        = string
  description = "Full VPC name (caller composes)."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC."
  default     = "10.0.0.0/16"
}

variable "aws_region" {
  type        = string
  description = "AWS region; used to derive AZ name from egress_subnet_az."
  default     = "ap-southeast-3"
}

variable "egress_subnet_cidr" {
  type        = string
  description = "CIDR block for the egress public subnet (hosts the NAT Gateway). Keep small (e.g. /28)."
}

variable "egress_subnet_az" {
  type        = string
  description = "AZ suffix for the egress subnet (e.g. \"a\", \"b\"). Becomes \"<aws_region><suffix>\"."
}

variable "egress_subnet_name" {
  type        = string
  description = "Full name for the egress subnet."
}

variable "igw_name" {
  type        = string
  description = "Full Internet Gateway name."
}

variable "nat_eip_name" {
  type        = string
  description = "Full EIP (for NAT) name."
}

variable "nat_gateway_name" {
  type        = string
  description = "Full NAT Gateway name."
}

variable "egress_route_table_name" {
  type        = string
  description = "Full name for the egress route table."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Extra tags merged onto every resource."
}

variable "enable_dns_hostnames" {
  type        = bool
  default     = true
  description = "Whether DNS hostnames are enabled on the VPC."
}

variable "enable_dns_support" {
  type        = bool
  default     = true
  description = "Whether DNS support is enabled on the VPC."
}

variable "map_public_ip_on_launch" {
  type        = bool
  default     = true
  description = "Whether instances launched into the egress subnet get a public IP."
}

variable "egress_subnet_tier" {
  type        = string
  default     = "public"
  description = "Value for the Tier tag on the egress subnet."
}

variable "egress_route_cidr" {
  type        = string
  default     = "0.0.0.0/0"
  description = "Destination CIDR for the egress route via the Internet Gateway."
}
