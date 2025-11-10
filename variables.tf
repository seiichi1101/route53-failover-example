variable "aws_region" {
  type    = string
  default = "ap-northeast-1"
}

variable "root_domain" {
  type        = string
  description = "Root domain (e.g., example.com)"
}

variable "record_name" {
  type        = string
  description = "Record name (left side). FQDN = record_name.root_domain"
}

# Network
variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "VPC CIDR block"
}
