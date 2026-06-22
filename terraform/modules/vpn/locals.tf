locals {
  pfx = "${var.project}-${var.env}"

  tags = merge({
    project    = var.project
    env        = var.env
    managed_by = "terraform"
  }, var.tags)
}
