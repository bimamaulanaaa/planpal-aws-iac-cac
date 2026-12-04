variable "secret_name" {
  description = "Full Secrets Manager secret name (caller composes)."
  type        = string
}

variable "secrets_data" {
  description = "Map of key-value pairs to store in Secrets Manager."
  type        = map(string)
  sensitive   = true
}

variable "component" {
  description = "Value for the Component tag applied to the Secrets Manager secret."
  type        = string
  default     = "secrets"
}

variable "recovery_window_in_days" {
  description = "Number of days AWS waits before permanently deleting the secret."
  type        = number
  default     = 30
}
