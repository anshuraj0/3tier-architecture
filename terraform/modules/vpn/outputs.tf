output "client_vpn_endpoint_id" {
  description = "ID of the Client VPN endpoint"
  value       = aws_ec2_client_vpn_endpoint.this.id
}

output "client_vpn_dns_name" {
  description = "DNS name of the Client VPN endpoint (used in .ovpn config)"
  value       = aws_ec2_client_vpn_endpoint.this.dns_name
}

output "vpn_security_group_id" {
  description = "Security group ID of the VPN endpoint"
  value       = aws_security_group.vpn.id
}

output "vpn_log_group_name" {
  description = "CloudWatch log group name for VPN connection logs"
  value       = aws_cloudwatch_log_group.vpn.name
}
