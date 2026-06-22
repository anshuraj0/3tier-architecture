variable "project" {
  description = "Project name — used as a prefix for all resource names"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,20}$", var.project))
    error_message = "project must be 3–21 lowercase alphanumeric characters or hyphens, starting with a letter."
  }
}

variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-west-2"
}

variable "owner" {
  description = "Team or individual responsible for these resources"
  type        = string
}
