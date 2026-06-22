locals {
  tags = {
    project    = var.project
    managed_by = "terraform"
    owner      = var.owner
  }
}
