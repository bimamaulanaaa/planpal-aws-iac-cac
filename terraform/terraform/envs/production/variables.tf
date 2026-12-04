variable "env" {
  type        = string
  description = "Full environment name (Env tag value)."
  default     = "production"

  validation {
    condition     = var.env == "production"
    error_message = "This is the production env folder — env must be \"production\"."
  }
}

variable "name_token" {
  type        = string
  description = "Short token used in length-capped resource names (ALB/target-group names cap at 32 chars). Kept short; the full env name lives in var.env / the Env tag."
  default     = "prd"
}

variable "project" {
  type        = string
  description = "Project tag value applied to every resource."
  default     = "planpal"
}

variable "region" {
  type        = string
  description = "AWS region."
  default     = "ap-southeast-3"
}

variable "aws_account_id" {
  type        = string
  description = "12-digit AWS account id. Safety check via allowed_account_ids."

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be exactly 12 digits."
  }
}

variable "global_state_bucket" {
  type        = string
  description = "S3 bucket holding the global env's Terraform state. Same as backend.tf bucket."
  default     = "planpal-tfstate-123456789012"
}

variable "global_state_key" {
  type        = string
  description = "Key path to the global env's tfstate inside the bucket."
  default     = "global/terraform.tfstate"
}

variable "public_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))
  description = "Public subnets to create inside the shared VPC. Carved from 10.8.10.0/24."
}

variable "private_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))
  description = "Private subnets to create inside the shared VPC."
}

variable "public_fqdn" {
  type        = string
  description = <<-EOT
    Public FQDN users hit. The ACM cert from envs/global covers
    `example.com` + `*.example.com`.

    Wildcard SANs match exactly ONE label level, so the FQDN must be
    a direct subdomain of `example.com` (e.g.
    `planpal.example.com`).

    A two-level subdomain like `planpal-prd.planpal.example.com`
    is NOT covered by the wildcard -- browsers will show "not secure".
  EOT
  default     = "planpal.example.com"
}

variable "private_zone_name" {
  type        = string
  description = "Name of the private hosted zone (set in global)."
  default     = "private.example.com"
}

variable "private_dns_subdomain" {
  type        = string
  description = "Subdomain prefix inside the private zone — records become `<svc>.<this>.<private_zone_name>`."
  default     = "planpal-prd.planpal"
}

variable "iam_permissions_boundary_arn" {
  type        = string
  description = "Permissions boundary attached to every role this env creates."
  default     = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
}

variable "ses_from_domain" {
  type        = string
  description = "Domain the backend can send mail FROM. SES SendEmail is scoped to *@<this>. Match the verified SES domain identity."
  default     = "example.com"
}

variable "rds_instance_class" {
  type        = string
  default     = "db.t4g.small"
  description = "RDS instance class (learner-allowed t3.*/t4g.* nano-medium)."
}

variable "rds_allocated_storage_gb" {
  type        = number
  default     = 20
  description = "RDS storage in GB (minimum 20)."
}

variable "rds_multi_az" {
  type        = bool
  default     = true
  description = "Multi-AZ for production."
}

variable "nats_instance_type" {
  type    = string
  default = "t3.small"
}

variable "nats_data_volume_size_gb" {
  type    = number
  default = 8
}

variable "backend_instance_type" {
  type    = string
  default = "t3.small"
}

variable "backend_port" {
  type    = number
  default = 8088
}

variable "backend_health_path" {
  type    = string
  default = "/api/v1/health"
}

variable "backend_min_size" {
  type    = number
  default = 2
}

variable "backend_max_size" {
  type    = number
  default = 4
}

variable "backend_desired_capacity" {
  type    = number
  default = 2
}

variable "web_instance_type" {
  type    = string
  default = "t3.small"
}

variable "web_port" {
  type    = number
  default = 3000
}

variable "web_health_path" {
  type    = string
  default = "/"
}

variable "web_min_size" {
  type    = number
  default = 2
}

variable "web_max_size" {
  type    = number
  default = 4
}

variable "web_desired_capacity" {
  type    = number
  default = 2
}
