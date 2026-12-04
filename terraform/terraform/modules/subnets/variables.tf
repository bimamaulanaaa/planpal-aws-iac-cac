variable "name_prefix" {
  type        = string
  description = "Naming prefix for all subnet/route-table/endpoint resources (e.g. `planpal-prd`)."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be 3-32 chars, lowercase letters/digits/hyphens, starting with a letter and not ending in a hyphen."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags merged onto every resource (overrides module defaults on key collision)."
}

variable "vpc" {
  type = object({
    id                  = string
    internet_gateway_id = string
    nat_gateway_id      = string
  })

  description = <<-EOT
    The shared VPC + its IGW + its NAT, as IDs. Typically wired from
    `data.terraform_remote_state.global.outputs`:

      vpc = {
        id                  = data.terraform_remote_state.global.outputs.vpc_id
        internet_gateway_id = data.terraform_remote_state.global.outputs.internet_gateway_id
        nat_gateway_id      = data.terraform_remote_state.global.outputs.nat_gateway_id
      }
  EOT

  validation {
    condition     = can(regex("^vpc-[0-9a-f]{8,17}$", var.vpc.id))
    error_message = "vpc.id must look like vpc-xxxxxxxx."
  }

  validation {
    condition     = can(regex("^igw-[0-9a-f]{8,17}$", var.vpc.internet_gateway_id))
    error_message = "vpc.internet_gateway_id must look like igw-xxxxxxxx."
  }

  validation {
    condition     = can(regex("^nat-[0-9a-f]{8,17}$", var.vpc.nat_gateway_id))
    error_message = "vpc.nat_gateway_id must look like nat-xxxxxxxx."
  }
}

variable "public_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))

  description = <<-EOT
    Public subnets to create. Keyed by short name (e.g. "a", "b").

    Example:
      public_subnets = {
        a = { cidr = "10.8.10.0/27",  az = "ap-southeast-3a", az_suffix = "3a" }
        b = { cidr = "10.8.10.32/27", az = "ap-southeast-3b", az_suffix = "3b" }
      }
  EOT

  validation {
    condition     = length(var.public_subnets) >= 1
    error_message = "Provide at least 1 public subnet (>= 2 recommended for ALB multi-AZ)."
  }
}

variable "private_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))

  description = "Private subnets to create. Same shape as public_subnets."

  validation {
    condition     = length(var.private_subnets) >= 1
    error_message = "Provide at least 1 private subnet (>= 2 recommended for RDS Multi-AZ)."
  }
}

variable "map_public_ip_on_launch" {
  type        = bool
  default     = false
  description = "Whether public subnets auto-assign public IPs to launched instances. Default false — the ALB doesn't need it, and we don't put EC2 in public subnets."
}

variable "s3_endpoint_enabled" {
  type        = bool
  default     = true
  description = "Whether to create the S3 gateway VPC endpoint on the private route table. Free; lets private subnets reach S3 without NAT data charges."
}
