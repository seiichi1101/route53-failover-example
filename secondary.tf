# -----------------------------
# Secondary (Failover): S3 (Private) + CloudFront (OAC)
# -----------------------------

resource "aws_s3_bucket" "failover" {
  bucket = local.s3_bucket_name
}

resource "aws_s3_bucket_public_access_block" "failover" {
  bucket                  = aws_s3_bucket.failover.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# index.html for S3
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.failover.id
  key          = "index.html"
  content_type = "text/plan"
  content      = "Failover site (CloudFront → S3)"
}

# OAC
resource "aws_cloudfront_origin_access_control" "oac" {
  name                              = "oac-${local.fqdn}"
  description                       = "OAC for ${local.fqdn}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "failover" {
  enabled             = true
  comment             = "Failover distribution for ${local.fqdn}"
  aliases             = [local.fqdn]
  default_root_object = "index.html"

  origin {
    domain_name              = aws_s3_bucket.failover.bucket_regional_domain_name
    origin_id                = "s3-failover"
    origin_access_control_id = aws_cloudfront_origin_access_control.oac.id
  }

  default_cache_behavior {
    target_origin_id       = "s3-failover"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = ["GET", "HEAD"]
    cached_methods  = ["GET", "HEAD"]

    compress = true

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  price_class = "PriceClass_100"

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.cf_cert_validation.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "failover-cf-${local.fqdn}"
  }

  depends_on = [aws_acm_certificate_validation.cf_cert_validation]
}

data "aws_iam_policy_document" "s3_oac_policy" {
  statement {
    sid    = "AllowCloudFrontServicePrincipalRead"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.failover.arn}/*"]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.failover.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "failover" {
  bucket = aws_s3_bucket.failover.id
  policy = data.aws_iam_policy_document.s3_oac_policy.json
}
