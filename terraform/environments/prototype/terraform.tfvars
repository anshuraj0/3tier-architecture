project = "anshu"
env     = "prototype"
region  = "eu-west-2"
owner   = "platform-team"

vpc_cidr             = "10.1.0.0/16"
availability_zones   = ["eu-west-2a"]
public_subnet_cidrs  = ["10.1.1.0/24"]
private_subnet_cidrs = ["10.1.10.0/24"]
data_subnet_cidrs       = ["10.1.20.0/24"]
management_subnet_cidrs = ["10.1.30.0/24"]

api_image_tag     = "latest"
private_zone_name = "internal.anshu-prototype.local"

monthly_budget_usd  = "30"
budget_alert_emails = ["platform-team@example.com"]
