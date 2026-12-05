variable "name" {
  description = "Name prefix. The replication group ID is NAME-cache (40 characters max)."
  type        = string

  validation {
    condition     = length(var.name) <= 34
    error_message = "name must be 34 characters or fewer so NAME-cache fits ElastiCache's 40-character limit."
  }
}

variable "vpc_id" {
  description = "VPC ID for the cache security group."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the cache subnet group (one per AZ)."
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Client security groups allowed to connect on port 6379."
  type        = list(string)
  default     = []
}

variable "engine_version" {
  description = "Valkey engine version."
  type        = string
  default     = "8.2"
}

variable "parameter_group_family" {
  description = "Parameter group family matching engine_version (valkey8 or valkey9)."
  type        = string
  default     = "valkey8"
}

variable "node_type" {
  description = "Cache node type."
  type        = string
  default     = "cache.t4g.small"
}

variable "num_nodes" {
  description = "Number of nodes (1 primary + replicas). At least 2 for Multi-AZ failover."
  type        = number
  default     = 2

  validation {
    condition     = var.num_nodes >= 2 && var.num_nodes <= 6
    error_message = "num_nodes must be between 2 and 6."
  }
}

variable "app_access_string" {
  description = "Valkey ACL access string for the IAM-authenticated application user."
  type        = string
  default     = "on ~* +@all -@dangerous"
}

variable "snapshot_retention_days" {
  description = "Days to keep automatic snapshots (0 disables backups)."
  type        = number
  default     = 7
}

variable "data_kms_key_arn" {
  description = "KMS key ARN for encryption at rest."
  type        = string
}

variable "logs_kms_key_arn" {
  description = "KMS key ARN for the slow and engine log groups."
  type        = string
}

variable "log_retention_days" {
  description = "Retention, in days, for cache log groups."
  type        = number
  default     = 365
}
