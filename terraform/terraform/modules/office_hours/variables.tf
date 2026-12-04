variable "name_prefix" {
  type        = string
  description = "Naming prefix for the scheduler role, policy, and schedules."
}

variable "region" {
  type        = string
  description = "AWS region the target instances live in (used to build their ARNs)."
}

variable "instance_ids" {
  type        = list(string)
  description = "EC2 instance ids to stop at stop_expression and start at start_expression."

  validation {
    condition     = length(var.instance_ids) > 0
    error_message = "instance_ids must contain at least one instance id."
  }
}

variable "permissions_boundary_arn" {
  type        = string
  description = "IAM permissions boundary attached to the scheduler role (required in the learner account)."
}

variable "timezone" {
  type        = string
  description = "IANA timezone the cron expressions are evaluated in."
  default     = "Asia/Jakarta"
}

variable "start_expression" {
  type        = string
  description = "EventBridge Scheduler expression for the daily start (default 08:00)."
  default     = "cron(0 8 * * ? *)"
}

variable "stop_expression" {
  type        = string
  description = "EventBridge Scheduler expression for the daily stop (default 18:00)."
  default     = "cron(0 18 * * ? *)"
}

variable "component" {
  type        = string
  description = "Value for the Component tag on the scheduler role."
  default     = "cost"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Extra tags merged onto the scheduler role. Project/Owner/Env come from provider default_tags."
}
