# -----------------------------
# Main: Route53 Resources Only
# -----------------------------

locals {
  fqdn               = "${var.record_name}.${var.root_domain}"
  s3_bucket_name     = "failover-site-${replace(var.root_domain, ".", "-")}"
  cloudfront_zone_id = "Z2FDTNDATAQYW2"
}

# Route53 Hosted Zone (Data Source)
data "aws_route53_zone" "main" {
  name         = var.root_domain
  private_zone = false
}

# -----------------------------
# ACM Certificates
# -----------------------------

# ACM Certificate for ALB (ap-northeast-1)
resource "aws_acm_certificate" "alb_cert" {
  domain_name       = local.fqdn
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "alb-cert-${local.fqdn}"
  }
}

# ACM Certificate for CloudFront (us-east-1)
resource "aws_acm_certificate" "cf_cert" {
  provider          = aws.us_east_1
  domain_name       = local.fqdn
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "cf-cert-${local.fqdn}"
  }
}

# DNS Validation Record
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.alb_cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  }
  zone_id = data.aws_route53_zone.main.zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]
}

# Certificate Validations
resource "aws_acm_certificate_validation" "alb_cert_validation" {
  certificate_arn         = aws_acm_certificate.alb_cert.arn
  validation_record_fqdns = [for r in aws_route53_record.cert_validation : r.fqdn]
}

resource "aws_acm_certificate_validation" "cf_cert_validation" {
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.cf_cert.arn
  validation_record_fqdns = [for r in aws_route53_record.cert_validation : r.fqdn]
}

# -----------------------------
# Primary Health Check
# -----------------------------
resource "aws_route53_health_check" "primary" {
  fqdn              = local.fqdn
  port              = 443
  type              = "HTTPS"
  resource_path     = "/"
  failure_threshold = 3
  request_interval  = 10
  regions           = ["ap-northeast-1", "us-east-1", "eu-west-1"]

  tags = {
    Name = "hc-${local.fqdn}"
  }
}

# -----------------------------
# Weighted
#   - Primary: weight=100
#   - Secondary: weight=0
# -----------------------------

# Primary (ALIAS → ALB)
resource "aws_route53_record" "primary" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = local.fqdn
  type    = "A"

  set_identifier  = "primary"
  health_check_id = aws_route53_health_check.primary.id

  weighted_routing_policy {
    weight = 100
  }

  alias {
    name                   = aws_lb.primary.dns_name
    zone_id                = aws_lb.primary.zone_id
    evaluate_target_health = true
  }
}

# Secondary (ALIAS → CloudFront)
resource "aws_route53_record" "secondary" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = local.fqdn
  type    = "A"

  set_identifier = "secondary"

  weighted_routing_policy {
    weight = 0
  }

  alias {
    name                   = aws_cloudfront_distribution.failover.domain_name
    zone_id                = local.cloudfront_zone_id
    evaluate_target_health = false
  }
}
