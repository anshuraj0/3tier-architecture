variable "project" {
  type    = string
  default = "anshu"
}

variable "env" {
  type    = string
  default = "dev"
}

variable "region" {
  type    = string
  default = "eu-west-2"
}

variable "owner" {
  type    = string
  default = "platform-team"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "availability_zones" {
  type    = list(string)
  default = ["eu-west-2a", "eu-west-2b"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "data_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.20.0/24", "10.0.21.0/24"]
}

variable "api_image_tag" {
  type    = string
  default = "latest"
}

variable "private_zone_name" {
  type    = string
  default = "internal.anshu.local"
}

variable "vpn_server_certificate_arn" {
  type      = string
  sensitive = true
}

variable "vpn_client_root_certificate_arn" {
  type      = string
  sensitive = true
}
