variable "name" {
  description = "Name prefix for the SNS topic and alarms."
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key ARN for SNS topic encryption. Its policy must allow cloudwatch.<dns_suffix>."
  type        = string
}

variable "alarm_email" {
  description = "Optional email address subscribed to the alarm topic."
  type        = string
  default     = null
}

variable "alb_arn_suffix" {
  description = "ALB ARN suffix for the ALB alarms."
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Target group ARN suffix for target alarms."
  type        = string
}

variable "ecs_cluster_name" {
  description = "ECS cluster name for service alarms."
  type        = string
}

variable "ecs_service_name" {
  description = "ECS service name for service alarms."
  type        = string
}

variable "cache_cluster_ids" {
  description = "ElastiCache node IDs to alarm on. Empty creates no cache alarms."
  type        = list(string)
  default     = []
}
