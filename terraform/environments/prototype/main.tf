# =======================================================================
# Sandbox Environment — root module
#
# Purpose: isolated space for prototyping and experimental work.
# Kept deliberately minimal and cheap:
#   - Single AZ (no HA)
#   - Single NAT Gateway
#   - No VPN (prototype has no sensitive data; ECS Exec used instead)
#   - No WAF (no production traffic)
#   - Smallest Fargate task sizes + SPOT capacity
#   - Smallest RDS instance, no multi-AZ, short backup retention
#   - Separate VPC CIDR from DEV — fully isolated, no shared resources
#
# Guardrails vs DEV:
#   - Separate AWS account (recommended) or at minimum separate VPC
#   - Separate state file (this file)
#   - Separate budget alert
#   - Deletion protection disabled — prototype resources can be torn down freely
# =======================================================================

# -----------------------------------------------------------------------
# 1. Networking — single AZ, single NAT
# -----------------------------------------------------------------------
module "networking" {
  source = "../../modules/networking"

  project    = var.project
  env        = var.env
  region     = local.region

  vpc_cidr             = var.vpc_cidr
  availability_zones   = [var.availability_zones[0]] # Single AZ for prototype
  public_subnet_cidrs  = [var.public_subnet_cidrs[0]]
  private_subnet_cidrs = [var.private_subnet_cidrs[0]]
  data_subnet_cidrs    = [var.data_subnet_cidrs[0]]

  management_subnet_cidrs = [var.management_subnet_cidrs[0]]

  single_nat_gateway      = true
  flow_log_retention_days = 7 # Short retention — prototype is ephemeral
}

# -----------------------------------------------------------------------
# 2. Frontend — no WAF, cheapest price class
# -----------------------------------------------------------------------
module "frontend" {
  source = "../../modules/frontend"

  project    = var.project
  env        = var.env
  account_id = local.account_id

  domain_name            = ""
  cloudfront_price_class = "PriceClass_100"
  enable_waf             = false # WAF adds ~$5/month — not needed for prototype

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
}

# -----------------------------------------------------------------------
# 3. Backend Service — smallest possible compute, all Spot
# -----------------------------------------------------------------------
module "api" {
  source = "../../modules/backend_service"

  project    = var.project
  env        = var.env
  region     = local.region
  account_id = local.account_id

  service_name = "api"
  vpc_id       = module.networking.vpc_id
  vpc_cidr     = module.networking.vpc_cidr

  private_subnet_ids = module.networking.private_subnet_ids_list
  data_subnet_cidrs  = var.data_subnet_cidrs

  service_dns_name = "api.${var.private_zone_name}"
  container_port   = 8000
  image_tag        = var.api_image_tag

  # Absolute minimum for experimentation
  task_cpu      = 256
  task_memory   = 512
  desired_count = 1
  min_capacity  = 1
  max_capacity  = 2
  use_spot      = true # 70% cheaper — fine for prototype

  health_check_path = "/health"

  environment_variables = [
    { name = "ENV", value = var.env },
    { name = "LOG_LEVEL", value = "debug" }
  ]

  secret_arns = {
    DB_SECRET_JSON = module.database.db_secret_arn
  }

  log_retention_days = 7
  alarm_sns_arn      = ""
}

# -----------------------------------------------------------------------
# 4. Database — smallest RDS, no HA, minimal backup
# -----------------------------------------------------------------------
module "database" {
  source = "../../modules/database"

  project = var.project
  env     = var.env
  vpc_id  = module.networking.vpc_id

  data_subnet_ids       = module.networking.data_subnet_ids_list
  ecs_security_group_id = module.api.ecs_security_group_id

  instance_class        = "db.t4g.micro"
  allocated_storage     = 20
  max_allocated_storage = 20 # No autoscaling — hard cap for prototype
  multi_az              = false
  backup_retention_days = 1  # Minimal backups — prototype data is disposable

  enable_performance_insights     = false # Save cost in prototype
  max_connections_alarm_threshold = 20
  alarm_sns_arn                   = ""
}

# -----------------------------------------------------------------------
# 5. DNS — internal zone for prototype
# No VPN module — prototype access via ECS Exec (aws ecs execute-command)
# -----------------------------------------------------------------------
module "dns" {
  source = "../../modules/dns"

  project = var.project
  env     = var.env
  vpc_id  = module.networking.vpc_id

  private_zone_name = var.private_zone_name
  api_alb_dns_name  = module.api.alb_dns_name
  api_alb_zone_id   = module.api.alb_zone_id
  db_endpoint       = module.database.db_instance_address
}

# -----------------------------------------------------------------------
# AWS Budgets — tight limit for prototype
# -----------------------------------------------------------------------
resource "aws_budgets_budget" "prototype" {
  name         = "${var.project}-${var.env}-monthly-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_usd
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = var.budget_alert_emails
  }
}
