# -------------------------------------------------------------------
# CloudWatch Logs - VPN connection logs
# Records who connected, when, from which source IP, and duration.
# Essential for security auditing of remote access.
# -------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "vpn" {
  name              = "/aws/vpn/${local.pfx}"
  retention_in_days = var.log_retention_days

  tags = local.tags
}

resource "aws_cloudwatch_log_stream" "vpn" {
  name           = "${local.pfx}-vpn-connections"
  log_group_name = aws_cloudwatch_log_group.vpn.name
}
