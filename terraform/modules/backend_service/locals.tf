locals {
  pfx = "${var.project}-${var.env}-${var.service_name}"

  tags = merge({
    project    = var.project
    env        = var.env
    service    = var.service_name
    managed_by = "terraform"
  }, var.tags)
}
