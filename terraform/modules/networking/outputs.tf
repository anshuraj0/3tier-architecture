output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Map of AZ → public subnet ID"
  value       = { for az, s in aws_subnet.public : az => s.id }
}

output "private_subnet_ids" {
  description = "Map of AZ → private subnet ID"
  value       = { for az, s in aws_subnet.private : az => s.id }
}

output "data_subnet_ids" {
  description = "Map of AZ → data subnet ID"
  value       = { for az, s in aws_subnet.data : az => s.id }
}

output "public_subnet_ids_list" {
  description = "Ordered list of public subnet IDs"
  value       = values({ for az, s in aws_subnet.public : az => s.id })
}

output "private_subnet_ids_list" {
  description = "Ordered list of private subnet IDs"
  value       = values({ for az, s in aws_subnet.private : az => s.id })
}

output "data_subnet_ids_list" {
  description = "Ordered list of data subnet IDs"
  value       = values({ for az, s in aws_subnet.data : az => s.id })
}
