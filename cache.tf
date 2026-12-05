################################################################################
# ElastiCache for Valkey: Multi-AZ, TLS required, KMS at rest, IAM auth
################################################################################

# Users and group. The built-in "default" user is replaced with a disabled
# one, and the application authenticates as an IAM-enabled user (short-lived
# SigV4 tokens, no static passwords). For IAM users ElastiCache requires the
# user ID and user name to be the same.
module "cache_user_group" {
  source  = "terraform-aws-modules/elasticache/aws//modules/user-group"
  version = "1.11.2"

  create        = var.enable_cache
  engine        = "valkey"
  user_group_id = "${local.name}-users"

  default_user = {
    user_id       = "${local.name}-default"
    engine        = "valkey"
    access_string = "off -@all"
    authentication_mode = {
      type = "no-password-required"
    }
  }

  users = {
    app = {
      user_id       = local.cache_user_name
      user_name     = local.cache_user_name
      engine        = "valkey"
      access_string = var.cache_access_string
      authentication_mode = {
        type = "iam"
      }
    }
  }
}

module "cache" {
  #checkov:skip=CKV2_AWS_5:Security group is attached to the replication group by the module.
  source  = "terraform-aws-modules/elasticache/aws"
  version = "1.11.2"

  create = var.enable_cache

  replication_group_id = local.cache_replication_group_id
  description          = "${local.name} Valkey cache"

  engine         = "valkey"
  engine_version = var.cache_engine_version
  node_type      = var.cache_node_type
  port           = 6379

  num_cache_clusters         = var.cache_num_nodes
  automatic_failover_enabled = true
  multi_az_enabled           = true

  transit_encryption_enabled = true
  transit_encryption_mode    = "required"
  at_rest_encryption_enabled = true
  kms_key_arn                = aws_kms_key.data.arn

  user_group_ids = var.enable_cache ? [module.cache_user_group.group_id] : null

  auto_minor_version_upgrade = true
  apply_immediately          = false
  maintenance_window         = "sun:08:00-sun:09:00"
  snapshot_window            = "06:00-07:00"
  snapshot_retention_limit   = var.cache_snapshot_retention_days

  create_parameter_group = true
  parameter_group_family = var.cache_parameter_group_family

  create_subnet_group = true
  subnet_ids          = module.vpc.elasticache_subnets

  vpc_id = module.vpc.vpc_id
  security_group_rules = {
    ingress_ecs = {
      description                  = "Valkey from the ECS service"
      referenced_security_group_id = module.ecs_service.security_group_id
    }
  }

  log_delivery_configuration = {
    slow-log = {
      destination_type                       = "cloudwatch-logs"
      log_format                             = "json"
      cloudwatch_log_group_name              = "${local.cache_replication_group_id}/slow-log"
      cloudwatch_log_group_retention_in_days = var.log_retention_days
      cloudwatch_log_group_kms_key_id        = aws_kms_key.logs.arn
    }
    engine-log = {
      destination_type                       = "cloudwatch-logs"
      log_format                             = "json"
      cloudwatch_log_group_name              = "${local.cache_replication_group_id}/engine-log"
      cloudwatch_log_group_retention_in_days = var.log_retention_days
      cloudwatch_log_group_kms_key_id        = aws_kms_key.logs.arn
    }
  }
}
