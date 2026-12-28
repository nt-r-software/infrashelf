variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "app_port" {
  type = number

  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535
    error_message = "app_port must be an unprivileged port (1024-65535)."
  }
}

variable "ingress_cidrs" {
  type        = set(string)
  description = "Networks allowed to reach the edge on 443."

  validation {
    condition     = !contains(var.ingress_cidrs, "0.0.0.0/0")
    error_message = "Open-to-the-world ingress is not allowed by this catalog."
  }
}

variable "s3_prefix_list_id" {
  type = string
}

variable "allow_internet_https_egress" {
  type        = bool
  description = "Let the app open HTTPS connections to any address (needs a NAT path)."
  default     = false
}
