# -------------------------------------------------------------------
# RDS Security Group
# Only accepts PostgreSQL (5432) from the ECS tasks security group.
# No ingress from anywhere else - not from the public subnet,
# not from the VPN, not from the internet.
# -------------------------------------------------------------------

resource "aws_security_group" "rds" {
  name        = "${local.pfx}-sg-rds"
  description = "RDS - accepts PostgreSQL only from ECS task security group"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from ECS tasks only"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.ecs_security_group_id]
  }

  # No egress needed - RDS does not initiate outbound connections
  egress {
    description = "No outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = []
  }

  tags = merge(local.tags, { Name = "${local.pfx}-sg-rds" })
}
