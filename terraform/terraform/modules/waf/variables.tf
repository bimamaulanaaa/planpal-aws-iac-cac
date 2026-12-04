variable "name" {
  description = "Name of the WAFv2 Web ACL. Also used to derive CloudWatch metric names."
  type        = string
}

variable "component" {
  description = "Component tag applied to the Web ACL (required by policy/main.rego)."
  type        = string
  default     = "security"
}

variable "alb_arn" {
  description = "ARN of the regional ALB to associate this Web ACL with."
  type        = string
}

variable "rate_limit_per_5min" {
  description = "Rate-limit threshold in requests per 5-minute window, aggregated per source IP. Requests over the limit are blocked."
  type        = number
  default     = 2000
}

variable "tags" {
  description = "Extra tags applied to the Web ACL (merged with Name + Component)."
  type        = map(string)
  default     = {}
}
