# ============================================================
# AMAZON ROUTE 53
# ============================================================
#
# Route 53 is optional during local development because a real
# AWS account, registered domain, and deployed ALB are required.
#
# When AWS infrastructure is available, set:
#
#   enable_route53 = true
#
# and provide the real domain and ALB information.
# ============================================================


# ------------------------------------------------------------
# Route 53 Hosted Zone
# ------------------------------------------------------------

resource "aws_route53_zone" "main" {
  count = var.enable_route53 ? 1 : 0

  name = var.domain_name

  tags = {
    Name = "${var.project_name}-${var.environment}-hosted-zone"
  }
}


# ------------------------------------------------------------
# DNS Record pointing to the Application Load Balancer
# ------------------------------------------------------------

resource "aws_route53_record" "application" {
  count = (
    var.enable_route53 &&
    var.alb_dns_name != "" &&
    var.alb_zone_id != ""
  ) ? 1 : 0

  zone_id = aws_route53_zone.main[0].zone_id
  name    = var.application_domain
  type    = "A"

  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}