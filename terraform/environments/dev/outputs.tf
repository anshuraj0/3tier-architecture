output "vpc_id" {
  value = module.networking.vpc_id
}

output "public_subnet_ids" {
  value = module.networking.public_subnet_ids_list
}

output "private_subnet_ids" {
  value = module.networking.private_subnet_ids_list
}

output "data_subnet_ids" {
  value = module.networking.data_subnet_ids_list
}

output "cloudfront_domain" {
  value = module.frontend.cloudfront_domain_name
}

output "frontend_bucket" {
  value = module.frontend.bucket_name
}

output "api_ecr_repository_url" {
  value = module.api.ecr_repository_url
}

output "api_alb_dns" {
  value = module.api.alb_dns_name
}

output "db_endpoint" {
  value     = module.database.db_instance_address
  sensitive = true
}

output "vpn_endpoint_id" {
  value = module.vpn.client_vpn_endpoint_id
}

output "vpn_dns_name" {
  value = module.vpn.client_vpn_dns_name
}
