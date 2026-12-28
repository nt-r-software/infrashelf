variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "region" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "subnets" {
  type = map(object({
    public_cidr  = string
    private_cidr = string
  }))
}

variable "enable_nat_gateway" {
  type = bool
}

variable "ingress_cidrs" {
  type = set(string)
}

variable "app_port" {
  type = number
}

variable "bucket_name" {
  type = string
}

variable "object_prefix" {
  type = string
}

variable "noncurrent_version_days" {
  type = number
}

variable "kms_deletion_window_days" {
  type = number
}

variable "ami_id" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "root_volume_gib" {
  type = number
}
