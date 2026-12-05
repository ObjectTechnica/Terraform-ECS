output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs (ECS tasks)."
  value       = module.vpc.private_subnets
}

output "nat_public_ips" {
  description = "NAT gateway Elastic IPs (allowlist these for outbound calls to partner APIs)."
  value       = module.vpc.nat_public_ips
}

output "alb_dns_name" {
  description = "ALB DNS name."
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID (for alias records managed elsewhere)."
  value       = module.alb.zone_id
}

output "app_url" {
  description = "HTTPS URL of the application."
  value       = "https://${local.create_dns_record ? var.domain_name : module.alb.dns_name}"
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs_cluster.name
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = module.ecs_service.name
}

output "ecs_exec_command" {
  description = "Example ECS Exec command (only works while enable_execute_command is true)."
  value       = "aws ecs execute-command --cluster ${module.ecs_cluster.name} --task <TASK_ID> --container ${local.container_name} --interactive --command /bin/sh"
}

output "task_role_arn" {
  description = "IAM role the application containers run as."
  value       = module.ecs_service.tasks_iam_role_arn
}

output "cache_primary_endpoint" {
  description = "Valkey primary endpoint (TLS on port 6379). Null when enable_cache is false."
  value       = var.enable_cache ? module.cache.replication_group_primary_endpoint_address : null
}

output "cache_reader_endpoint" {
  description = "Valkey reader endpoint. Null when enable_cache is false."
  value       = var.enable_cache ? module.cache.replication_group_reader_endpoint_address : null
}

output "cache_username" {
  description = "IAM-authenticated Valkey user name for the application."
  value       = var.enable_cache ? local.cache_user_name : null
}

output "alarm_topic_arn" {
  description = "SNS topic that receives CloudWatch alarm notifications."
  value       = aws_sns_topic.alarms.arn
}

output "kms_logs_key_arn" {
  description = "CMK used for logs, ECS Exec and alarms."
  value       = aws_kms_key.logs.arn
}

output "kms_data_key_arn" {
  description = "CMK used for application data at rest."
  value       = aws_kms_key.data.arn
}

output "alb_logs_bucket" {
  description = "S3 bucket that receives ALB access and connection logs."
  value       = module.alb_logs_bucket.s3_bucket_id
}
