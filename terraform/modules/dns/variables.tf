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
  description = "ID of the VPC to associate the private hosted zone with"
  type        = string
}

variable "private_zone_name" {
  description = "Private DNS zone name (e.g. internal.anshu.dev). Must not be a real public domain."
  type        = string
  default     = "internal.anshu.local"
}

variable "api_alb_dns_name" {
  description = "DNS name of the internal ALB serving the backend API"
  type        = string
}

variable "api_alb_zone_id" {
  description = "Hosted zone ID of the internal ALB (needed for Route53 alias record)"
  type        = string
}

variable "db_endpoint" {
  description = "RDS instance endpoint hostname"
  type        = string
}

variable "extra_cname_records" {
  description = "Map of subdomain → target CNAME for additional internal services (e.g. admin → internal ALB DNS)"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Additional tags to merge onto all resources"
  type        = map(string)
  default     = {}
}
