variable "name" {
  type = string
}

variable "bucket_arn" {
  type = string
}

variable "kms_key_arn" {
  type = string
}

variable "object_prefix" {
  type        = string
  description = "Key prefix the application may read and write."

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]+$", var.object_prefix))
    error_message = "object_prefix must be a single non-empty path segment without wildcards."
  }
}
