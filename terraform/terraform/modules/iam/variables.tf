variable "policy_name" {
  description = "Full IAM policy name (caller composes)."
  type        = string
}

variable "role_names" {
  description = "Map of role key → full IAM role name. Keys (e.g. web/backend) are reused as the Role tag."
  type        = map(string)
}

variable "instance_profile_names" {
  description = "Map of role key → full instance-profile name. Keys must match var.role_names."
  type        = map(string)
}

variable "permissions_boundary_arn" {
  description = "IAM boundary ARN attached to every role (required for cohort accounts)."
  type        = string
  default     = null
}

variable "policy" {
  description = "IAM policy document (map) for the shared app-access policy."
  type        = any
}

variable "assume_role_policy" {
  description = "Trust policy document (map) used by every role."
  type        = any
}

variable "component" {
  description = "Value for the Component tag applied to IAM roles and instance profiles."
  type        = string
  default     = "iam"
}
