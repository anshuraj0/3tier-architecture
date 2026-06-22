# -------------------------------------------------------------------
# CloudWatch Log Group - required by the ECS awslogs log driver
# -------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${local.pfx}"
  retention_in_days = var.log_retention_days

  tags = local.tags
}
