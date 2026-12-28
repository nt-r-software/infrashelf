variable "name" {
  type        = string
  description = "Prefix for resource names."
}

variable "region" {
  type        = string
  description = "Region used to build the S3 gateway endpoint service name."
}

variable "vpc_cidr" {
  type        = string
  description = "IPv4 CIDR of the VPC."

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR."
  }
}

variable "subnets" {
  type = map(object({
    public_cidr  = string
    private_cidr = string
  }))
  description = "One public/private subnet pair per availability zone, keyed by AZ name."

  validation {
    condition     = length(var.subnets) >= 2
    error_message = "Provide at least two availability zones."
  }
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Create one NAT gateway per AZ (billed hourly)."
  default     = false
}
