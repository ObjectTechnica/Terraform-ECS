output "alb_arn" {
  description = "ALB ARN."
  value       = module.alb.arn
}

output "alb_arn_suffix" {
  description = "ALB ARN suffix (CloudWatch dimension)."
  value       = module.alb.arn_suffix
}

output "alb_dns_name" {
  description = "ALB DNS name."
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID."
  value       = module.alb.zone_id
}

output "alb_security_group_id" {
  description = "ALB security group ID (reference it from target security groups)."
  value       = module.alb.security_group_id
}

output "target_group_arn" {
  description = "ARN of the target group for the ECS service."
  value       = module.alb.target_groups["app"].arn
}

output "target_group_arn_suffix" {
  description = "Target group ARN suffix (CloudWatch dimension)."
  value       = module.alb.target_groups["app"].arn_suffix
}

output "url" {
  description = "HTTPS URL of the application."
  value       = "https://${local.create_dns_record ? var.domain_name : module.alb.dns_name}"
}

output "web_acl_arn" {
  description = "WAF web ACL ARN (null when enable_waf is false)."
  value       = var.enable_waf ? aws_wafv2_web_acl.this[0].arn : null
}

output "logs_bucket_id" {
  description = "S3 bucket receiving ALB access and connection logs."
  value       = module.alb_logs_bucket.s3_bucket_id
}
