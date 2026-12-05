################################################################################
# ElastiCache for Valkey: Multi-AZ, TLS required, KMS at rest, IAM auth
################################################################################

data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

locals {
  replication_group_id = "${var.name}-cache"
  app_user_name        = "${var.name}-app"
  arn_prefix           = "arn:${data.aws_partition.current.partition}:elasticache:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}"
}

# Users and group. The built-in "default" user is replaced with a disabled
# one, and the application authenticates as an IAM-enabled user (short-lived
# SigV4 tokens, no static passwords). For IAM users ElastiCache requires the
# user ID and user name to be the same.
module "cache_user_group" {
  source  = "terraform-aws-modules/elasticache/aws//modules/user-group"
  version = "1.11.2"

  engine        = "valkey"
  user_group_id = "${var.name}-users"

  default_user = {
    user_id       = "${var.name}-default"
    engine        = "valkey"
    access_string = "off -@all"
    authentication_mode = {
      type = "no-password-required"
    }
  }

  users = {
    app = {
      user_id       = local.app_user_name
      user_name     = local.app_user_name
      engine        = "valkey"
      access_string = var.app_access_string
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

  replication_group_id = local.replication_group_id
  description          = "${var.name} Valkey cache"

  engine         = "valkey"
  engine_version = var.engine_version
  node_type      = var.node_type
  port           = 6379

  num_cache_clusters         = var.num_nodes
  automatic_failover_enabled = true
  multi_az_enabled           = true

  transit_encryption_enabled = true
  transit_encryption_mode    = "required"
  at_rest_encryption_enabled = true
  kms_key_arn                = var.data_kms_key_arn

  user_group_ids = [module.cache_user_group.group_id]

  auto_minor_version_upgrade = true
  apply_immediately          = false
  maintenance_window         = "sun:08:00-sun:09:00"
  snapshot_window            = "06:00-07:00"
  snapshot_retention_limit   = var.snapshot_retention_days

  create_parameter_group = true
  parameter_group_family = var.parameter_group_family

  create_subnet_group = true
  subnet_ids          = var.subnet_ids

  vpc_id = var.vpc_id
  security_group_rules = {
    for i, sg in var.allowed_security_group_ids : "ingress_${i}" => {
      description                  = "Valkey from an allowed client security group"
      referenced_security_group_id = sg
    }
  }

  log_delivery_configuration = {
    slow-log = {
      destination_type                       = "cloudwatch-logs"
      log_format                             = "json"
      cloudwatch_log_group_name              = "${local.replication_group_id}/slow-log"
      cloudwatch_log_group_retention_in_days = var.log_retention_days
      cloudwatch_log_group_kms_key_id        = var.logs_kms_key_arn
    }
    engine-log = {
      destination_type                       = "cloudwatch-logs"
      log_format                             = "json"
      cloudwatch_log_group_name              = "${local.replication_group_id}/engine-log"
      cloudwatch_log_group_retention_in_days = var.log_retention_days
      cloudwatch_log_group_kms_key_id        = var.logs_kms_key_arn
    }
  }
}
