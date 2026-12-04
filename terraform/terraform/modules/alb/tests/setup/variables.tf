variable "name" {
  type        = string
  description = "Short name prefix for the throwaway integration-test fixtures (kept short for the 32-char target-group limit)."
}

variable "region" {
  type        = string
  default     = "ap-southeast-3"
  description = "AWS region, matched to the test provider."
}
