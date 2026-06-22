# -------------------------------------------------------------------
# VPN Security Group
# Controls what VPN-connected clients can reach inside the VPC.
# The actual per-resource access is enforced by the SGs on each
# resource (RDS, ECS, internal ALB) - this SG is the VPN's identity.
# -------------------------------------------------------------------

resource "aws_security_group" "vpn" {
  name        = "${local.pfx}-sg-vpn"
  description = "Client VPN endpoint - controls VPN client traffic into VPC"
  vpc_id      = var.vpc_id

  # VPN clients need HTTPS to reach internal tools and APIs
  egress {
    description = "HTTPS to VPC resources"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Allow VPN clients to reach internal dashboards/admin panels on port 80
  egress {
    description = "HTTP to VPC resources"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # DNS resolution inside VPC
  egress {
    description = "DNS to VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(local.tags, { Name = "${local.pfx}-sg-vpn" })
}
