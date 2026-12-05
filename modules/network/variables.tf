variable "name" {
  description = "Name prefix for network resources."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC. Must be /16 for the built-in subnet layout."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr must be a valid /16 IPv4 CIDR."
  }
}

variable "azs" {
  description = "Availability Zone names to spread subnets across (2 or 3)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2 && length(var.azs) <= 3
    error_message = "Provide 2 or 3 Availability Zones."
  }
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway instead of one per AZ."
  type        = bool
  default     = false
}

variable "create_elasticache_subnets" {
  description = "Create dedicated subnets for ElastiCache."
  type        = bool
  default     = true
}

variable "interface_endpoints" {
  description = "Interface VPC endpoint services to create (for example ecr.api, logs). Empty list creates none. The S3 gateway endpoint is always created."
  type        = list(string)
  default     = []
}

variable "flow_log_kms_key_arn" {
  description = "KMS key ARN for the VPC flow log group."
  type        = string
}

variable "log_retention_days" {
  description = "Retention, in days, for the VPC flow log group."
  type        = number
  default     = 365
}

variable "iam_permissions_boundary_arn" {
  description = "Optional permissions boundary for the flow log IAM role."
  type        = string
  default     = null
}
