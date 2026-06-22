variable "project" {
  description = "Project name prefix"
  type        = string
}

variable "env" {
  description = "Environment name (dev, prototype, qa, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "prototype", "qa", "prod"], var.env)
    error_message = "env must be one of: dev, prototype, qa, prod."
  }
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block - used for authorization rule and SG egress"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs to associate with the VPN endpoint."
  type        = list(string)
}

variable "server_certificate_arn" {
  description = "ARN of the server TLS certificate in ACM. Generate with EasyRSA - see docs/vpn-cert-setup.md."
  type        = string
}

variable "client_root_certificate_arn" {
  description = "ARN of the client root CA certificate in ACM for mutual TLS authentication."
  type        = string
}

variable "client_cidr_block" {
  description = "CIDR block assigned to VPN clients. Must not overlap with the VPC CIDR. /22 supports up to 1022 clients."
  type        = string
  default     = "10.100.0.0/22"

  validation {
    condition     = can(cidrnetmask(var.client_cidr_block))
    error_message = "client_cidr_block must be a valid CIDR block."
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention for VPN connection logs"
  type        = number
  default     = 90
}

variable "tags" {
  description = "Additional tags to merge onto all resources"
  type        = map(string)
  default     = {}
}
