variable "env" {
  type        = string
  description = "Short env name. Pager8 runs as a single global environment."
  default     = "global"

  validation {
    condition     = var.env == "global"
    error_message = "This is the pager8-global env folder — env must be \"global\"."
  }
}

variable "project" {
  type        = string
  description = "Project tag for every Pager8 resource. Shared with the rest of the PlanPal estate; the -pager8 name segment keeps Pager8 resources distinct."
  default     = "planpal"
}

variable "component" {
  type        = string
  description = "Component tag applied via provider default_tags. Per-resource modules override it with their own component."
  default     = "api"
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
  description = "S3 bucket holding the global env's Terraform state."
  default     = "planpal-tfstate-123456789012"
}

variable "global_state_key" {
  type        = string
  description = "Key path to the global env's tfstate inside the bucket."
  default     = "global/terraform.tfstate"
}

variable "production_state_bucket" {
  type        = string
  description = "S3 bucket holding the planpal production env's Terraform state (ALB, RDS, subnets Pager8 attaches to)."
  default     = "planpal-tfstate-123456789012"
}

variable "production_state_key" {
  type        = string
  description = "Key path to the planpal production env's tfstate inside the bucket."
  default     = "production/terraform.tfstate"
}

variable "iam_permissions_boundary_arn" {
  type        = string
  description = "Permissions boundary attached to every role this env creates."
  default     = "arn:aws:iam::123456789012:policy/LearnerRoleBoundary-Ch1"
}

variable "backend_ami_name_pattern" {
  type        = string
  description = "Name filter for the self-built backend-runtime AMI Pager8 launches (reused from planpal's Packer build)."
  default     = "planpal-backend-*"
}

variable "pager8_database_name" {
  type        = string
  description = "Database name Pager8 uses on the shared production RDS. Ansible creates it if absent."
  default     = "pager8"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for the Pager8 ASG."
  default     = "t3.small"
}

variable "port" {
  type        = number
  description = "Port the Pager8 backend listens on."
  default     = 8080
}

variable "health_path" {
  type        = string
  description = "Target-group health-check path."
  default     = "/healthz"
}

variable "min_size" {
  type        = number
  description = "ASG minimum size. 0 = scaled down (post-verification)."
  default     = 0
}

variable "max_size" {
  type        = number
  description = "ASG maximum size."
  default     = 2
}

variable "desired_capacity" {
  type        = number
  description = "ASG desired capacity. 0 = scaled down; the module ignore_changes this, so scaling is done via the ASG API."
  default     = 0
}

variable "observability_mtls_secret_name" {
  type        = string
  description = "Name of the shared observability mTLS secret the telemetry agent reads. Owned by the planpal global env."
  default     = "planpal-observability-mtls"
}

variable "listener_rule_priority" {
  type        = number
  description = "Priority of the /v1/* + /healthz rule on the shared production ALB listener. Must not clash with planpal rules (api=100)."
  default     = 110
}
