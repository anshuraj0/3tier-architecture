output "zone_id" {
  description = "Route53 private hosted zone ID"
  value       = aws_route53_zone.private.zone_id
}

output "zone_name" {
  description = "Route53 private hosted zone name"
  value       = aws_route53_zone.private.name
}

output "api_fqdn" {
  description = "Fully qualified domain name for the backend API"
  value       = aws_route53_record.api.fqdn
}

output "db_fqdn" {
  description = "Fully qualified domain name for the database"
  value       = aws_route53_record.db.fqdn
}
