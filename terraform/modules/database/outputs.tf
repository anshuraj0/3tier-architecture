output "db_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.this.id
}

output "db_instance_address" {
  description = "Private DNS hostname of the RDS instance"
  value       = aws_db_instance.this.address
}

output "db_instance_port" {
  description = "Port the RDS instance listens on"
  value       = aws_db_instance.this.port
}

output "db_security_group_id" {
  description = "Security group ID attached to the RDS instance"
  value       = aws_security_group.rds.id
}

output "db_password" {
  description = "Generated database password - store securely after first apply"
  value       = random_password.db.result
  sensitive   = true
}
