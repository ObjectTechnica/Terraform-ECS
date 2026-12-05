output "replication_group_id" {
  description = "Replication group ID."
  value       = local.replication_group_id
}

output "primary_endpoint" {
  description = "Primary endpoint address (TLS)."
  value       = module.cache.replication_group_primary_endpoint_address
}

output "reader_endpoint" {
  description = "Reader endpoint address (TLS)."
  value       = module.cache.replication_group_reader_endpoint_address
}

output "port" {
  description = "Cache port."
  value       = 6379
}

output "security_group_id" {
  description = "Cache security group ID."
  value       = module.cache.security_group_id
}

output "app_user_name" {
  description = "IAM-authenticated user name for the application."
  value       = local.app_user_name
}

output "member_cluster_ids" {
  description = "Node (cache cluster) IDs, used as CloudWatch dimensions."
  value       = [for i in range(var.num_nodes) : format("%s-%03d", local.replication_group_id, i + 1)]
}

output "iam_connect_statement" {
  description = "IAM statement granting elasticache:Connect as the application user. Add it to the client's task role."
  value = {
    sid     = "ElastiCacheIamAuth"
    actions = ["elasticache:Connect"]
    resources = [
      "${local.arn_prefix}:replicationgroup:${local.replication_group_id}",
      "${local.arn_prefix}:user:${local.app_user_name}",
    ]
  }
}
