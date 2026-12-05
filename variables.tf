################################################################################
# General
################################################################################

variable "project" {
  description = "Project name. Used as the prefix for every resource name."
  type        = string
  default     = "objecttechnica"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project))
    error_message = "project must be 2-21 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name (for example dev, stage, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.environment))
    error_message = "environment must be 2-10 lowercase alphanumeric characters, starting with a letter."
  }
}

variable "region" {
  description = "AWS region to deploy into. Commercial (for example us-west-2) and GovCloud (us-gov-west-1, us-gov-east-1) are both supported."
  type        = string
  default     = "us-west-2"
}

variable "allowed_account_ids" {
  description = "If set, the provider refuses to run against any other AWS account ID."
  type        = list(string)
  default     = []
}

variable "use_fips_endpoint" {
  description = "Use FIPS 140-validated AWS API endpoints."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Extra tags merged into the provider default_tags (for example Owner, CostCenter, DataClassification)."
  type        = map(string)
  default     = {}
}

variable "iam_permissions_boundary_arn" {
  description = "Optional IAM permissions boundary applied to every IAM role this stack creates."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "Retention, in days, for all CloudWatch log groups this stack creates."
  type        = number
  default     = 365

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a value CloudWatch Logs accepts."
  }
}

################################################################################
# Network
################################################################################

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC. Must be /16 for the default subnet layout."
  type        = string
  default     = "10.10.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr must be a valid /16 IPv4 CIDR."
  }
}

variable "az_count" {
  description = "Number of Availability Zones to use (2 or 3)."
  type        = number
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3."
  }
}

variable "availability_zones" {
  description = "Optional explicit AZ names (for example [\"us-west-2a\", \"us-west-2b\", \"us-west-2c\"]). When empty, the first az_count available AZs are used."
  type        = list(string)
  default     = []
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway instead of one per AZ. Saves money but makes the AZ that hosts it a single point of failure for egress. Fine for dev, not for prod."
  type        = bool
  default     = false
}

variable "enable_vpc_interface_endpoints" {
  description = "Create interface VPC endpoints (PrivateLink) so tasks reach AWS APIs without the internet. Each endpoint is billed per AZ-hour."
  type        = bool
  default     = true
}

variable "vpc_interface_endpoints" {
  description = "Interface endpoint services to create when enable_vpc_interface_endpoints is true."
  type        = list(string)
  default     = ["ecr.api", "ecr.dkr", "logs", "kms", "ssm", "ssmmessages", "secretsmanager", "sts"]
}

################################################################################
# Load balancer and edge
################################################################################

variable "certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener (same region as the ALB)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws(-us-gov)?:acm:[a-z0-9-]+:[0-9]{12}:certificate/.+$", var.certificate_arn))
    error_message = "certificate_arn must be an ACM certificate ARN."
  }
}

variable "alb_ssl_policy" {
  description = "TLS security policy for the HTTPS listener. Default is AWS's recommended FIPS + hybrid post-quantum policy (TLS 1.3/1.2, GCM-only ECDHE ciphers)."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09"
}

variable "alb_internal" {
  description = "Create an internal (private) ALB instead of an internet-facing one."
  type        = bool
  default     = false
}

variable "alb_ingress_cidrs" {
  description = "IPv4 CIDRs allowed to reach the ALB on 80/443. Narrow this for internal or partner-only apps."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "alb_deletion_protection" {
  description = "Enable deletion protection on the ALB."
  type        = bool
  default     = true
}

variable "health_check_path" {
  description = "HTTP path the target group uses for health checks."
  type        = string
  default     = "/"
}

variable "enable_waf" {
  description = "Attach an AWS WAF web ACL (AWS managed rule groups and a rate limit) to the ALB."
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "Maximum requests per 5-minute window allowed from a single IP before WAF blocks it."
  type        = number
  default     = 2000
}

variable "route53_zone_id" {
  description = "Optional Route 53 hosted zone ID. When set together with domain_name, an alias A record is created for the ALB."
  type        = string
  default     = null
}

variable "domain_name" {
  description = "Optional DNS name (for example app.example.com) for the ALB alias record."
  type        = string
  default     = null
}

################################################################################
# ECS
################################################################################

variable "compute_mode" {
  description = "Where tasks run: FARGATE (serverless, default) or MANAGED_INSTANCES (ECS Managed Instances: AWS-patched EC2 for workloads that need specific instance types or GPUs)."
  type        = string
  default     = "FARGATE"

  validation {
    condition     = contains(["FARGATE", "MANAGED_INSTANCES"], var.compute_mode)
    error_message = "compute_mode must be FARGATE or MANAGED_INSTANCES."
  }
}

variable "fargate_spot_weight" {
  description = "Percentage (0-100) of tasks above the base of 1 placed on Fargate Spot. Spot can cut compute cost by up to 70% but tasks can be interrupted."
  type        = number
  default     = 0

  validation {
    condition     = var.fargate_spot_weight >= 0 && var.fargate_spot_weight <= 100
    error_message = "fargate_spot_weight must be between 0 and 100."
  }
}

variable "managed_instances_vcpu" {
  description = "vCPU range for ECS Managed Instances (used only when compute_mode is MANAGED_INSTANCES)."
  type = object({
    min = number
    max = number
  })
  default = { min = 1, max = 4 }
}

variable "managed_instances_memory_mib" {
  description = "Memory range, in MiB, for ECS Managed Instances (used only when compute_mode is MANAGED_INSTANCES)."
  type = object({
    min = number
    max = number
  })
  default = { min = 1024, max = 8192 }
}

variable "container_insights" {
  description = "CloudWatch Container Insights level for the cluster: enhanced, enabled or disabled."
  type        = string
  default     = "enhanced"

  validation {
    condition     = contains(["enhanced", "enabled", "disabled"], var.container_insights)
    error_message = "container_insights must be enhanced, enabled or disabled."
  }
}

variable "container_image" {
  description = "Container image to run. Pin it by digest (repo@sha256:...) for immutable, verifiable deployments."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8080
}

variable "container_user" {
  description = "Optional UID[:GID] to run the container as. Set this to a non-root user unless the image already does."
  type        = string
  default     = null
}

variable "container_readonly_root_filesystem" {
  description = "Mount the container root filesystem read-only. Forced to false while enable_execute_command is true."
  type        = bool
  default     = true
}

variable "container_environment" {
  description = "Plain-text environment variables for the container. Never put secrets here; use container_secrets."
  type        = map(string)
  default     = {}
}

variable "container_secrets" {
  description = "Map of environment variable name to Secrets Manager secret ARN or SSM SecureString parameter ARN. The task execution role is granted read access to exactly these ARNs."
  type        = map(string)
  default     = {}
}

variable "cpu_architecture" {
  description = "Task CPU architecture: X86_64 or ARM64 (Graviton: better price-performance and lower energy use; the image must support arm64)."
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

variable "desired_count" {
  description = "Initial number of tasks. Keep at least 2 so tasks are spread across AZs."
  type        = number
  default     = 2

  validation {
    condition     = var.desired_count >= 1
    error_message = "desired_count must be at least 1."
  }
}

variable "autoscaling_max_capacity" {
  description = "Maximum number of tasks the service can scale out to."
  type        = number
  default     = 10
}

variable "enable_execute_command" {
  description = "Break-glass shell access to running containers through ECS Exec (SSM, KMS-encrypted and logged). Leave off in steady state. Turning it on also makes the root filesystem writable."
  type        = bool
  default     = false
}

################################################################################
# Cache (ElastiCache for Valkey)
################################################################################

variable "enable_cache" {
  description = "Create an ElastiCache for Valkey replication group for the service."
  type        = bool
  default     = true
}

variable "cache_engine_version" {
  description = "Valkey engine version."
  type        = string
  default     = "8.2"
}

variable "cache_parameter_group_family" {
  description = "Parameter group family matching cache_engine_version (valkey8 for 8.x, valkey9 for 9.x)."
  type        = string
  default     = "valkey8"
}

variable "cache_node_type" {
  description = "ElastiCache node type. Graviton (g) types give the best price-performance."
  type        = string
  default     = "cache.t4g.small"
}

variable "cache_num_nodes" {
  description = "Number of cache nodes (1 primary + replicas). At least 2 for Multi-AZ automatic failover."
  type        = number
  default     = 2

  validation {
    condition     = var.cache_num_nodes >= 2 && var.cache_num_nodes <= 6
    error_message = "cache_num_nodes must be between 2 and 6."
  }
}

variable "cache_access_string" {
  description = "Valkey ACL access string for the application's IAM-authenticated cache user."
  type        = string
  default     = "on ~* +@all -@dangerous"
}

variable "cache_snapshot_retention_days" {
  description = "Days to keep automatic cache snapshots (0 disables backups)."
  type        = number
  default     = 7
}

################################################################################
# Monitoring
################################################################################

variable "alarm_email" {
  description = "Optional email address subscribed to the alarm SNS topic. The subscription must be confirmed from the inbox."
  type        = string
  default     = null
}
