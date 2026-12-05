variable "name" {
  description = "Name prefix for edge resources."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the ALB and its security group."
  type        = string
}

variable "vpc_cidr_block" {
  description = "VPC CIDR. ALB egress is limited to target_port inside this range."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the ALB: public subnets when internet-facing, private when internal."
  type        = list(string)
}

variable "internal" {
  description = "Create an internal ALB instead of an internet-facing one."
  type        = bool
  default     = false
}

variable "ingress_cidrs" {
  description = "IPv4 CIDRs allowed to reach the ALB on 80/443."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener."
  type        = string
}

variable "ssl_policy" {
  description = "TLS security policy for the HTTPS listener."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09"
}

variable "target_port" {
  description = "Port the targets (ECS tasks) listen on."
  type        = number
}

variable "health_check_path" {
  description = "HTTP path for target health checks."
  type        = string
  default     = "/"
}

variable "deletion_protection" {
  description = "Enable ALB deletion protection."
  type        = bool
  default     = true
}

variable "enable_waf" {
  description = "Create and attach an AWS WAF web ACL."
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "Requests per 5-minute window allowed from one IP before WAF blocks it."
  type        = number
  default     = 2000
}

variable "route53_zone_id" {
  description = "Optional hosted zone ID for an alias record."
  type        = string
  default     = null
}

variable "domain_name" {
  description = "Optional DNS name for the alias record."
  type        = string
  default     = null
}

variable "logs_kms_key_arn" {
  description = "KMS key ARN for the WAF log group."
  type        = string
}

variable "log_retention_days" {
  description = "Retention, in days, for WAF logs and ALB log objects in S3."
  type        = number
  default     = 365
}
