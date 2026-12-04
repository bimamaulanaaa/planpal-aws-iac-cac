variable "name_prefix" {
  type        = string
  description = "Naming prefix for resource names and the Name tag."

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must be a non-empty string."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Extra tags merged onto taggable resources. Project/Owner/Env come from the provider default_tags."
}

variable "enable_deletion_protection" {
  type        = bool
  description = "Prevent accidental terraform destroy of the ALB. Defaults to true."
  default     = true
}

variable "idle_timeout" {
  type        = number
  description = "Seconds the ALB keeps an idle connection open before closing it."
  default     = 60
}

variable "enable_http2" {
  type        = bool
  description = "Whether the ALB negotiates HTTP/2 on its HTTPS listeners."
  default     = true
}

variable "internal" {
  type        = bool
  description = "Whether the ALB is internal (private IPs, reachable only from within VPC or via VPN) or internet-facing. Set true and pass private subnet ids in public_subnet_ids for a VPN-only ALB."
  default     = false
}

variable "alb_security_group_id" {
  type        = string
  description = "SG attached to the ALB. Ingress scope depends on `internal` (0.0.0.0/0 for public ALBs, VPN client CIDR for internal)."
}

variable "access_logs_bucket" {
  type        = string
  description = "S3 bucket name for ALB access logs. null -> access logging disabled."
  default     = null
}

variable "access_logs_enabled" {
  type        = bool
  description = "Whether ALB access logging is on. Defaults to false to avoid S3 storage cost; set true together with access_logs_bucket to start writing logs."
  default     = false
}

variable "access_logs_prefix" {
  type        = string
  description = "Key prefix for ALB access logs in the bucket."
  default     = "alb"
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Subnet ids (>= 2 in different AZs) where the ALB nodes live. Named 'public_' for legacy compat; pass private subnet ids when `internal = true`."

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "ALB needs >= 2 subnets in different AZs."
  }
}

variable "acm_certificate_arn" {
  type        = string
  description = "Validated ACM certificate ARN to attach to the 443 listener. Pass from modules/acm output."
}

variable "web_target_group_arn" {
  type        = string
  description = "Target group ARN for the web client. From modules/target_groups."
}

variable "listener_rules" {
  type = list(object({
    name             = string
    priority         = number
    target_group_arn = string
    path_patterns    = list(string)
  }))
  description = "Path-based forward rules on the HTTPS listener. One rule per entry (via count). Empty (default) means the listener default action (web target group) serves every path."
  default     = []
}
