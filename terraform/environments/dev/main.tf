# =======================================================================
# DEV Environment — root module
# =======================================================================

module "networking" {
  source = "../../modules/networking"

  project    = var.project
  env        = var.env
  region     = local.region

  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  data_subnet_cidrs    = var.data_subnet_cidrs

  single_nat_gateway = true
}

module "frontend" {
  source = "../../modules/frontend"

  project    = var.project
  env        = var.env
  account_id = local.account_id

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
}

module "api" {
  source = "../../modules/backend_service"

  project    = var.project
  env        = var.env
  region     = local.region
  account_id = local.account_id

  service_name       = "api"
  vpc_id             = module.networking.vpc_id
  vpc_cidr           = module.networking.vpc_cidr
  private_subnet_ids = module.networking.private_subnet_ids_list
  data_subnet_cidrs  = var.data_subnet_cidrs

  container_port = 8000
  image_tag      = var.api_image_tag
  task_cpu       = 256
  task_memory    = 512
  desired_count  = 1

  health_check_path = "/health"

  environment_variables = [
    { name = "ENV", value = var.env },
    { name = "LOG_LEVEL", value = "info" }
  ]

  log_retention_days = 30
}

module "database" {
  source = "../../modules/database"

  project = var.project
  env     = var.env
  vpc_id  = module.networking.vpc_id

  data_subnet_ids       = module.networking.data_subnet_ids_list
  ecs_security_group_id = module.api.ecs_security_group_id

  instance_class        = "db.t4g.micro"
  allocated_storage     = 20
  max_allocated_storage = 50
  multi_az              = false
  backup_retention_days = 7
}

module "vpn" {
  source = "../../modules/vpn"

  project = var.project
  env     = var.env
  vpc_id  = module.networking.vpc_id
  vpc_cidr = module.networking.vpc_cidr

  private_subnet_ids = module.networking.private_subnet_ids_list

  server_certificate_arn      = var.vpn_server_certificate_arn
  client_root_certificate_arn = var.vpn_client_root_certificate_arn
  client_cidr_block           = "10.100.0.0/22"
}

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
