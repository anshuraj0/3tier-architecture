# -------------------------------------------------------------------
# IAM - two roles, both scoped to least privilege
#
# task_execution_role  : used by the ECS control plane to pull images
#                        from ECR, write logs, and fetch secrets.
#                        The task itself does NOT use this role.
#
# task_role            : used by the running container process.
#                        Only gets permissions the application needs
#                        (e.g. SSM for ECS Exec, specific S3 paths).
# -------------------------------------------------------------------

# ---- Task Execution Role ----------------------------------------
resource "aws_iam_role" "task_execution" {
  name = "${local.pfx}-role-task-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

# AWS-managed policy covers ECR pull + CloudWatch Logs write
resource "aws_iam_role_policy_attachment" "task_execution" {
  role       = aws_iam_role.task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Allow ECS to read the specific secrets this service needs
resource "aws_iam_role_policy" "task_execution_secrets" {
  count = length(var.secret_arns) > 0 ? 1 : 0
  name  = "${local.pfx}-policy-secrets"
  role  = aws_iam_role.task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = values(var.secret_arns)
    }]
  })
}

# ---- Task Role --------------------------------------------------
resource "aws_iam_role" "task_role" {
  name = "${local.pfx}-role-task"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

# SSM permissions required for ECS Exec (interactive debugging)
resource "aws_iam_role_policy" "task_exec" {
  name = "${local.pfx}-policy-ecs-exec"
  role = aws_iam_role.task_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel"
      ]
      Resource = "*"
    }]
  })
}
