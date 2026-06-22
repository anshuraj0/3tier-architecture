# -------------------------------------------------------------------
# Security Groups - created first without cross-references,
# then rules added separately to avoid circular dependency.
# -------------------------------------------------------------------

resource "aws_security_group" "alb" {
  name        = "${local.pfx}-sg-alb"
  description = "Internal ALB - accepts HTTP from VPC only"
  vpc_id      = var.vpc_id

  tags = merge(local.tags, { Name = "${local.pfx}-sg-alb" })
}

resource "aws_security_group" "ecs_tasks" {
  name        = "${local.pfx}-sg-ecs"
  description = "ECS tasks - accepts traffic only from its internal ALB"
  vpc_id      = var.vpc_id

  tags = merge(local.tags, { Name = "${local.pfx}-sg-ecs" })
}

# ALB ingress - HTTP from VPC only (internal ALB, never public internet)
resource "aws_security_group_rule" "alb_ingress_http" {
  type              = "ingress"
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from VPC"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = [var.vpc_cidr]
}

# ALB egress - forward to ECS tasks only
resource "aws_security_group_rule" "alb_egress_to_ecs" {
  type                     = "egress"
  security_group_id        = aws_security_group.alb.id
  description              = "Forward to ECS tasks"
  from_port                = var.container_port
  to_port                  = var.container_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.ecs_tasks.id
}

# ECS ingress - from ALB only
resource "aws_security_group_rule" "ecs_ingress_from_alb" {
  type                     = "ingress"
  security_group_id        = aws_security_group.ecs_tasks.id
  description              = "From internal ALB only"
  from_port                = var.container_port
  to_port                  = var.container_port
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.alb.id
}

# ECS egress - HTTPS to AWS services via NAT
resource "aws_security_group_rule" "ecs_egress_https" {
  type              = "egress"
  security_group_id = aws_security_group.ecs_tasks.id
  description       = "HTTPS outbound for ECR, CloudWatch"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
}

# ECS egress - PostgreSQL to data subnet
resource "aws_security_group_rule" "ecs_egress_postgres" {
  type              = "egress"
  security_group_id = aws_security_group.ecs_tasks.id
  description       = "PostgreSQL to data subnet"
  from_port         = 5432
  to_port           = 5432
  protocol          = "tcp"
  cidr_blocks       = var.data_subnet_cidrs
}
