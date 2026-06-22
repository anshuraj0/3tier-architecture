terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

# -------------------------------------------------------------------
# DB Subnet Group - data subnets only
# -------------------------------------------------------------------
resource "aws_db_subnet_group" "this" {
  name        = "${local.pfx}-db-subnet-group"
  subnet_ids  = var.data_subnet_ids
  description = "RDS subnet group for ${local.pfx} - data tier only"

  tags = merge(local.tags, { Name = "${local.pfx}-db-subnet-group" })
}

# -------------------------------------------------------------------
# Parameter Group
# -------------------------------------------------------------------
resource "aws_db_parameter_group" "this" {
  name        = "${local.pfx}-pg"
  family      = var.parameter_group_family
  description = "Parameter group for ${local.pfx}"

  tags = local.tags

  lifecycle {
    create_before_destroy = true
  }
}

# -------------------------------------------------------------------
# Random password - never hardcoded
# -------------------------------------------------------------------
resource "random_password" "db" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# -------------------------------------------------------------------
# RDS Instance
# publicly_accessible = false - enforced at resource level
# -------------------------------------------------------------------
resource "aws_db_instance" "this" {
  identifier = "${local.pfx}-db"

  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp2"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.db_username
  password = random_password.db.result

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  parameter_group_name   = aws_db_parameter_group.this.name

  publicly_accessible = false

  multi_az               = var.multi_az
  deletion_protection    = false
  skip_final_snapshot    = true

  backup_retention_period = var.backup_retention_days
  backup_window           = "02:00-03:00"
  maintenance_window      = "Mon:03:00-Mon:04:00"

  auto_minor_version_upgrade = true

  tags = merge(local.tags, { Name = "${local.pfx}-db" })
}
