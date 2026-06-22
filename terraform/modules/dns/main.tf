terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -------------------------------------------------------------------
# Route53 Private Hosted Zone
# Only resolvable from within the VPC (or over VPN).
# Provides human-readable names for internal services so code never
# hardcodes ALB DNS names or RDS endpoint hostnames.
#
# Example: api.internal.anshu.dev → internal ALB DNS name
#          db.internal.anshu.dev  → RDS instance endpoint
# -------------------------------------------------------------------

resource "aws_route53_zone" "private" {
  name    = var.private_zone_name
  comment = "Private zone for ${local.pfx} - internal service discovery"

  vpc {
    vpc_id = var.vpc_id
  }

  tags = merge(local.tags, { Name = "${local.pfx}-private-zone" })
}

# -------------------------------------------------------------------
# A record - backend API (alias to internal ALB)
# -------------------------------------------------------------------
resource "aws_route53_record" "api" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "api.${var.private_zone_name}"
  type    = "A"

  alias {
    name                   = var.api_alb_dns_name
    zone_id                = var.api_alb_zone_id
    evaluate_target_health = true
  }
}

# -------------------------------------------------------------------
# CNAME record - database
# -------------------------------------------------------------------
resource "aws_route53_record" "db" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "db.${var.private_zone_name}"
  type    = "CNAME"
  ttl     = 300
  records = [var.db_endpoint]
}

# -------------------------------------------------------------------
# Additional service records (optional, passed in as a map)
# Allows root module to register any extra services without touching
# this module - follows the open/closed principle.
# -------------------------------------------------------------------
resource "aws_route53_record" "extra" {
  for_each = var.extra_cname_records

  zone_id = aws_route53_zone.private.zone_id
  name    = "${each.key}.${var.private_zone_name}"
  type    = "CNAME"
  ttl     = 300
  records = [each.value]
}
