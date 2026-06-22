locals {
  # Consistent naming prefix: {project}-{env}
  # Usage: "${local.pfx}-vpc", "${local.pfx}-subnet-public" etc.
  pfx = "${var.project}-${var.env}"

  tags = merge({
    project    = var.project
    env        = var.env
    managed_by = "terraform"
  }, var.tags)
}
