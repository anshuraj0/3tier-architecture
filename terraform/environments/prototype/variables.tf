variable "project" {
  description = "Project name"
  type        = string
  default     = "anshu"
}

variable "env" {
  description = "Environment name"
  type        = string
  default     = "prototype"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-2"
}

variable "owner" {
  description = "Team responsible for this environment"
  type        = string
  default     = "platform-team"
}

variable "vpc_cidr" {
  description = "VPC CIDR — must not overlap with dev (10.0.0.0/16)"
  type        = string
  default     = "10.1.0.0/16"
}

variable "availability_zones" {
  type    = list(string)
  default = ["eu-west-2a"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.1.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.1.10.0/24"]
}

variable "data_subnet_cidrs" {
  type    = list(string)
  default = ["10.1.20.0/24"]
}

variable "management_subnet_cidrs" {
  description = "CIDR blocks for management subnets — one per AZ"
  type        = list(string)
  default     = ["10.1.30.0/24"]
}

variable "api_image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "latest"
}

variable "private_zone_name" {
  type    = string
  default = "internal.anshu-prototype.local"
}

variable "monthly_budget_usd" {
  description = "Monthly spend limit for prototype — kept intentionally low"
  type        = string
  default     = "30"
}

variable "budget_alert_emails" {
  type    = list(string)
  default = []
}
