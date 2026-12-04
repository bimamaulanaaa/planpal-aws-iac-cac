variable "env" {
  type        = string
  description = "Short environment name. Pinned to staging in this folder."
  default     = "staging"

  validation {
    condition     = var.env == "staging"
    error_message = "This is the staging env folder -- env must be \"staging\"."
  }
}

variable "project" {
  type        = string
  description = "Project slug used as the resource name prefix and Project tag."
  default     = "planpal"
}

variable "name_token" {
  type        = string
  description = "Short staging token used in resource names so length-capped names (e.g. ALB target groups, max 32 chars) stay within the limit. The full environment name remains var.env."
  default     = "stg"
}

variable "region" {
  type        = string
  description = "AWS region for the staging stack."
  default     = "ap-southeast-3"
}

variable "aws_account_id" {
  type        = string
  description = "Learner AWS account id. Guards the provider against running in the wrong account."

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be a 12-digit AWS account id."
  }
}

variable "global_state_bucket" {
  type        = string
  description = "S3 bucket that holds the global env remote state."
  default     = "planpal-tfstate-123456789012"
}

variable "global_state_key" {
  type        = string
  description = "State key for the global env (shared VPC, NAT, ACM, Route 53)."
  default     = "global/terraform.tfstate"
}

variable "permissions_boundary_arn" {
  type        = string
  description = "IAM permissions boundary attached to every role created in this env."
  default     = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
}

variable "public_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))
  description = "Public subnets carved from the shared VPC, keyed by AZ suffix."
}

variable "private_subnets" {
  type = map(object({
    cidr      = string
    az        = string
    az_suffix = string
  }))
  description = "Private subnets carved from the shared VPC, keyed by AZ suffix."
}

variable "map_public_ip_on_launch" {
  type        = bool
  description = "Whether instances in the public subnets get a public IP automatically."
  default     = false
}

variable "s3_endpoint_enabled" {
  type        = bool
  description = "Create the gateway S3 VPC endpoint so private hosts reach S3 without the NAT."
  default     = true
}

variable "backend_port" {
  type        = number
  description = "Port the backend API listens on (ALB target + security group ingress)."
  default     = 8088
}

variable "web_port" {
  type        = number
  description = "Port the web frontend listens on (ALB target + security group ingress)."
  default     = 3000
}

variable "public_fqdn" {
  type        = string
  description = "Public hostname for the staging app, served by the ALB."
  default     = "planpal-staging.example.com"
}

variable "private_zone_name" {
  type        = string
  description = "Private Route 53 zone name used for internal service records."
  default     = "private.example.com"
}

variable "rds_instance_class" {
  type        = string
  description = "RDS instance class for staging."
  default     = "db.t4g.micro"
}

variable "rds_allocated_storage_gb" {
  type        = number
  description = "RDS allocated storage in GB."
  default     = 20
}

variable "nats_instance_type" {
  type        = string
  description = "EC2 instance type for the NATS host."
  default     = "t3.small"
}

variable "nats_data_volume_size_gb" {
  type        = number
  description = "NATS data EBS volume size in GB."
  default     = 8
}

variable "backend_instance_type" {
  type        = string
  description = "EC2 instance type for the backend ASG."
  default     = "t3.small"
}

variable "backend_health_path" {
  type        = string
  description = "Target group health-check path for the backend ASG."
  default     = "/api/v1/health"
}

variable "backend_min_size" {
  type        = number
  description = "Backend ASG minimum size."
  default     = 1
}

variable "backend_max_size" {
  type        = number
  description = "Backend ASG maximum size."
  default     = 2
}

variable "backend_desired_capacity" {
  type        = number
  description = "Backend ASG desired capacity."
  default     = 1
}

variable "web_instance_type" {
  type        = string
  description = "EC2 instance type for the web ASG."
  default     = "t3.small"
}

variable "web_health_path" {
  type        = string
  description = "Target group health-check path for the web ASG."
  default     = "/"
}

variable "web_min_size" {
  type        = number
  description = "Web ASG minimum size."
  default     = 1
}

variable "web_max_size" {
  type        = number
  description = "Web ASG maximum size."
  default     = 2
}

variable "web_desired_capacity" {
  type        = number
  description = "Web ASG desired capacity."
  default     = 1
}
