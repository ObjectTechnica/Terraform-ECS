################################################################################
# General
################################################################################

variable "name" {
  description = "Name for the cluster, service and task family."
  type        = string
}

variable "logs_kms_key_arn" {
  description = "KMS key ARN for log groups and the ECS Exec session channel."
  type        = string
}

variable "log_retention_days" {
  description = "Retention, in days, for container and ECS Exec log groups."
  type        = number
  default     = 365
}

variable "iam_permissions_boundary_arn" {
  description = "Optional permissions boundary for every IAM role the module creates."
  type        = string
  default     = null
}

################################################################################
# Cluster and capacity
################################################################################

variable "compute_mode" {
  description = "FARGATE or MANAGED_INSTANCES."
  type        = string
  default     = "FARGATE"

  validation {
    condition     = contains(["FARGATE", "MANAGED_INSTANCES"], var.compute_mode)
    error_message = "compute_mode must be FARGATE or MANAGED_INSTANCES."
  }
}

variable "fargate_spot_weight" {
  description = "Percentage (0-100) of tasks above the base of 1 placed on Fargate Spot."
  type        = number
  default     = 0

  validation {
    condition     = var.fargate_spot_weight >= 0 && var.fargate_spot_weight <= 100
    error_message = "fargate_spot_weight must be between 0 and 100."
  }
}

variable "managed_instances_vcpu" {
  description = "vCPU range for ECS Managed Instances."
  type = object({
    min = number
    max = number
  })
  default = { min = 1, max = 4 }
}

variable "managed_instances_memory_mib" {
  description = "Memory range, in MiB, for ECS Managed Instances."
  type = object({
    min = number
    max = number
  })
  default = { min = 1024, max = 8192 }
}

variable "container_insights" {
  description = "Container Insights level: enhanced, enabled or disabled."
  type        = string
  default     = "enhanced"

  validation {
    condition     = contains(["enhanced", "enabled", "disabled"], var.container_insights)
    error_message = "container_insights must be enhanced, enabled or disabled."
  }
}

################################################################################
# Networking and load balancing
################################################################################

variable "vpc_id" {
  description = "VPC ID (used for the Managed Instances security group)."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for tasks (and Managed Instances hosts)."
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group ID of the load balancer allowed to reach the container port."
  type        = string
}

variable "target_group_arn" {
  description = "Target group ARN the service registers tasks with."
  type        = string
}

variable "additional_egress_rules" {
  description = "Extra egress rules for the service security group (for example to a cache), merged with the default HTTPS egress."
  type = map(object({
    description                  = optional(string)
    from_port                    = optional(number)
    to_port                      = optional(number)
    ip_protocol                  = optional(string, "tcp")
    cidr_ipv4                    = optional(string)
    referenced_security_group_id = optional(string)
  }))
  default = {}
}

################################################################################
# Task and container
################################################################################

variable "container_name" {
  description = "Name of the application container."
  type        = string
  default     = "app"
}

variable "container_image" {
  description = "Container image, preferably pinned by digest."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
}

variable "container_user" {
  description = "Optional UID[:GID] to run the container as."
  type        = string
  default     = null
}

variable "container_readonly_root_filesystem" {
  description = "Mount the root filesystem read-only (forced to false while enable_execute_command is true)."
  type        = bool
  default     = true
}

variable "container_environment" {
  description = "Plain-text environment variables."
  type        = map(string)
  default     = {}
}

variable "additional_environment" {
  description = "Environment variables supplied by other modules (for example cache connection details)."
  type        = map(string)
  default     = {}
}

variable "container_secrets" {
  description = "Map of env var name to Secrets Manager or SSM SecureString ARN."
  type        = map(string)
  default     = {}
}

variable "cpu_architecture" {
  description = "X86_64 or ARM64."
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "task_cpu" {
  description = "Task-level CPU units (1 vCPU = 1024)."
  type        = number
  default     = 512
}

variable "task_memory" {
  description = "Task-level memory in MiB."
  type        = number
  default     = 1024
}

variable "additional_task_iam_statements" {
  description = "Extra IAM statements for the task role (for example elasticache:Connect)."
  type = list(object({
    sid       = optional(string)
    actions   = list(string)
    resources = list(string)
  }))
  default = []
}

################################################################################
# Service
################################################################################

variable "desired_count" {
  description = "Initial number of tasks and the autoscaling minimum."
  type        = number
  default     = 2
}

variable "autoscaling_max_capacity" {
  description = "Maximum number of tasks."
  type        = number
  default     = 10
}

variable "enable_execute_command" {
  description = "Break-glass ECS Exec access. Also makes the root filesystem writable."
  type        = bool
  default     = false
}
