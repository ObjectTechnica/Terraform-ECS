output "cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs_cluster.name
}

output "cluster_arn" {
  description = "ECS cluster ARN."
  value       = module.ecs_cluster.arn
}

output "service_name" {
  description = "ECS service name."
  value       = module.ecs_service.name
}

output "security_group_id" {
  description = "Security group ID attached to the service's tasks."
  value       = module.ecs_service.security_group_id
}

output "task_role_arn" {
  description = "IAM role the application containers run as."
  value       = module.ecs_service.tasks_iam_role_arn
}

output "task_execution_role_arn" {
  description = "IAM role ECS uses to pull images, fetch secrets and write logs."
  value       = module.ecs_service.task_exec_iam_role_arn
}

output "exec_log_group_name" {
  description = "Log group that receives ECS Exec session transcripts."
  value       = module.ecs_cluster.cloudwatch_log_group_name
}
