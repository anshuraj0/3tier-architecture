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

variable "region" {
  description = "AWS region"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid CIDR block."
  }
}

variable "availability_zones" {
  description = "List of AZs to deploy subnets into (1 for prototype, 2+ for dev/prod)"
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 1
    error_message = "At least one availability zone must be specified."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets - one per AZ"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private/application subnets - one per AZ"
  type        = list(string)
}

variable "data_subnet_cidrs" {
  description = "CIDR blocks for data subnets - one per AZ"
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway instead of one per AZ. Reduces cost for non-prod environments."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags to merge onto all resources"
  type        = map(string)
  default     = {}
}
