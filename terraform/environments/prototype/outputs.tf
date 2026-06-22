output "vpc_id" {
  description = "Sandbox VPC ID"
  value       = module.networking.vpc_id
}

output "cloudfront_domain" {
  description = "CloudFront domain for the prototype frontend"
  value       = module.frontend.cloudfront_domain_name
}

output "frontend_bucket" {
  description = "S3 bucket for prototype frontend assets"
  value       = module.frontend.bucket_name
}

output "api_ecr_repository_url" {
  description = "ECR URL for the prototype API service"
  value       = module.api.ecr_repository_url
}

output "api_internal_url" {
  description = "Internal HTTPS URL for the prototype API (ECS Exec access only)"
  value       = "https://${module.dns.api_fqdn}"
}

output "db_secret_arn" {
  description = "Secrets Manager ARN for prototype DB credentials"
  value       = module.database.db_secret_arn
}
