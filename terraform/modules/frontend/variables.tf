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

variable "account_id" {
  description = "AWS account ID - appended to S3 bucket name to ensure global uniqueness"
  type        = string
}

variable "tags" {
  description = "Additional tags to merge onto all resources"
  type        = map(string)
  default     = {}
}
