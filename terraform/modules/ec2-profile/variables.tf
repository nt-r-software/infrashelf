variable "name" {
  type = string
}

variable "ami_id" {
  type = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]{17}$", var.ami_id))
    error_message = "ami_id must look like ami- followed by 17 hex characters."
  }
}

variable "instance_type" {
  type = string
}

variable "root_volume_gib" {
  type = number
}

variable "security_group_id" {
  type = string
}

variable "instance_profile_name" {
  type = string
}
