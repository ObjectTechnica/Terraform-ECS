output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs (ECS tasks)."
  value       = module.network.private_subnet_ids
}

output "nat_public_ips" {
  description = "NAT gateway Elastic IPs (allowlist these for outbound calls to partner APIs)."
  value       = module.network.nat_public_ips
}

output "alb_dns_name" {
  description = "ALB DNS name."
  value       = module.edge.alb_dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID (for alias records managed elsewhere)."
  value       = module.edge.alb_zone_id
}

output "app_url" {
  description = "HTTPS URL of the application."
  value       = module.edge.url
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = module.ecs.service_name
}

output "ecs_exec_command" {
  description = "Example ECS Exec command (only works while enable_execute_command is true)."
  value       = "aws ecs execute-command --cluster ${module.ecs.cluster_name} --task <TASK_ID> --container app --interactive --command /bin/sh"
}

output "task_role_arn" {
  description = "IAM role the application containers run as."
  value       = module.ecs.task_role_arn
}

output "cache_primary_endpoint" {
  description = "Valkey primary endpoint (TLS on port 6379). Null when enable_cache is false."
  value       = var.enable_cache ? module.cache[0].primary_endpoint : null
}

output "cache_reader_endpoint" {
  description = "Valkey reader endpoint. Null when enable_cache is false."
  value       = var.enable_cache ? module.cache[0].reader_endpoint : null
}

output "cache_username" {
  description = "IAM-authenticated Valkey user name for the application."
  value       = var.enable_cache ? module.cache[0].app_user_name : null
}

output "alarm_topic_arn" {
  description = "SNS topic that receives CloudWatch alarm notifications."
  value       = module.monitoring.alarm_topic_arn
}

output "kms_logs_key_arn" {
  description = "CMK used for logs, ECS Exec and alarms."
  value       = module.kms.logs_key_arn
}

output "kms_data_key_arn" {
  description = "CMK used for application data at rest."
  value       = module.kms.data_key_arn
}

output "alb_logs_bucket" {
  description = "S3 bucket that receives ALB access and connection logs."
  value       = module.edge.logs_bucket_id
}
