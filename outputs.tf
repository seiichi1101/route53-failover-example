# Network Outputs
output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_a_id" {
  description = "Public subnet A ID"
  value       = aws_subnet.public_a.id
}

output "public_subnet_b_id" {
  description = "Public subnet B ID"
  value       = aws_subnet.public_b.id
}

output "internet_gateway_id" {
  description = "Internet Gateway ID"
  value       = aws_internet_gateway.main.id
}

# Primary Outputs
output "primary_alb_arn" {
  description = "Primary ALB ARN"
  value       = aws_lb.primary.arn
}

output "primary_alb_dns_name" {
  description = "Primary ALB DNS name"
  value       = aws_lb.primary.dns_name
}

output "primary_alb_zone_id" {
  description = "Primary ALB zone ID"
  value       = aws_lb.primary.zone_id
}

# Secondary Outputs
output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.failover.id
}

output "cloudfront_domain_name" {
  description = "CloudFront domain name"
  value       = aws_cloudfront_distribution.failover.domain_name
}

output "s3_bucket_name" {
  description = "S3 bucket name for failover"
  value       = aws_s3_bucket.failover.id
}

output "s3_bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.failover.arn
}

# Route53 Outputs
output "route53_zone_id" {
  description = "Route53 Zone ID"
  value       = data.aws_route53_zone.main.zone_id
}

output "route53_fqdn" {
  description = "Route53 FQDN"
  value       = local.fqdn
}

output "health_check_id" {
  description = "Route53 health check ID"
  value       = aws_route53_health_check.primary.id
}

# URLs
output "primary_url" {
  description = "Primary site URL (via Route53)"
  value       = "https://${local.fqdn}"
}

output "primary_direct_url" {
  description = "Primary ALB direct access URL"
  value       = "https://${aws_lb.primary.dns_name}"
}

output "cloudfront_direct_url" {
  description = "CloudFront direct access URL"
  value       = "https://${aws_cloudfront_distribution.failover.domain_name}"
}
