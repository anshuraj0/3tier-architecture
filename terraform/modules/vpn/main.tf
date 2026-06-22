terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -------------------------------------------------------------------
# AWS Client VPN Endpoint
#
# Mutual TLS authentication: both server and client present certs.
# Certificates are uploaded to ACM (server cert + client CA cert).
#
# How it works:
#   1. Developer installs the AWS VPN Client on their machine
#   2. They import the .ovpn config file (contains client cert + key)
#   3. Connect → assigned an IP from client_cidr_block
#   4. Traffic to the VPC routes through the VPN tunnel
#   5. Internal tools (admin panels, APIs) are reachable via VPN only
#
# Certificate setup (run once, before terraform apply):
#   See /docs/vpn-cert-setup.md for the EasyRSA commands to generate
#   server and client certificates and upload them to ACM.
# -------------------------------------------------------------------

resource "aws_ec2_client_vpn_endpoint" "this" {
  description            = "${local.pfx} Client VPN"
  server_certificate_arn = var.server_certificate_arn
  client_cidr_block      = var.client_cidr_block
  vpc_id                 = var.vpc_id
  security_group_ids     = [aws_security_group.vpn.id]
  split_tunnel           = true # Only VPC-bound traffic goes through VPN (cost + performance)

  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = var.client_root_certificate_arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.vpn.name
    cloudwatch_log_stream = aws_cloudwatch_log_stream.vpn.name
  }

  dns_servers = [cidrhost(var.vpc_cidr, 2)] # VPC DNS resolver (.2 of VPC CIDR)

  tags = merge(local.tags, { Name = "${local.pfx}-client-vpn" })
}

# -------------------------------------------------------------------
# Target Network Association
# Associates the VPN endpoint with the private subnet so connected
# clients can reach all private resources.
# -------------------------------------------------------------------
resource "aws_ec2_client_vpn_network_association" "this" {
  count = length(var.private_subnet_ids)

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  subnet_id              = var.private_subnet_ids[count.index]
}

# -------------------------------------------------------------------
# Authorization Rule
# Grants all VPN clients access to the full VPC CIDR.
# For internal tools, traffic is further restricted by security groups
# on the target resources - not at the VPN authorization level.
# -------------------------------------------------------------------
resource "aws_ec2_client_vpn_authorization_rule" "vpc_access" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  target_network_cidr    = var.vpc_cidr
  authorize_all_groups   = true
  description            = "Allow all VPN clients to reach VPC CIDR"
}
