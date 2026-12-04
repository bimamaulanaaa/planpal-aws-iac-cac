variable "bucket_name" {
  description = "Full S3 bucket name (caller composes from name_prefix)."
  type        = string
}

variable "component" {
  description = "Value for the Component tag applied to the S3 bucket."
  type        = string
  default     = "storage"
}

variable "versioning_status" {
  description = "Versioning status for the S3 bucket (e.g. Enabled, Suspended)."
  type        = string
  default     = "Enabled"
}

variable "sse_algorithm" {
  description = "Server-side encryption algorithm applied by default to the bucket."
  type        = string
  default     = "AES256"
}

variable "block_public_acls" {
  description = "Whether to block public ACLs on the bucket."
  type        = bool
  default     = true
}

variable "block_public_policy" {
  description = "Whether to block public bucket policies on the bucket."
  type        = bool
  default     = true
}

variable "ignore_public_acls" {
  description = "Whether to ignore public ACLs on the bucket."
  type        = bool
  default     = true
}

variable "restrict_public_buckets" {
  description = "Whether to restrict public bucket policies on the bucket."
  type        = bool
  default     = true
}

variable "force_destroy" {
  description = "Allow Terraform to delete a non-empty bucket (empties all objects/versions first). Keep false; set true only for disposable buckets (e.g. rebuildable CI artifacts) that must be replaced on a rename."
  type        = bool
  default     = false
}
