# -------------------------------------------------------------------
# Internal Application Load Balancer
# internal = true - no public IP, unreachable from the internet.
# FastAPI backend endpoints are never exposed publicly.
# -------------------------------------------------------------------

resource "aws_lb" "this" {
  name               = "${local.pfx}-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.private_subnet_ids

  enable_deletion_protection = false

  tags = local.tags
}

# -------------------------------------------------------------------
# Target Group
# -------------------------------------------------------------------
resource "aws_lb_target_group" "this" {
  name        = "${local.pfx}-tg"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    path                = var.health_check_path
    matcher             = "200"
  }

  deregistration_delay = 30

  tags = local.tags
}

# -------------------------------------------------------------------
# HTTP Listener (port 80)
# Internal ALB uses HTTP - traffic never leaves the VPC.
# -------------------------------------------------------------------
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}
