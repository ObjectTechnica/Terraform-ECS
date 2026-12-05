################################################################################
# Root module: composes the child modules in ./modules
#
#   kms -> network -> edge -> ecs <-> cache -> monitoring
################################################################################

module "kms" {
  source = "./modules/kms"

  name = local.name
}

module "network" {
  source = "./modules/network"

  name                         = local.name
  vpc_cidr                     = var.vpc_cidr
  azs                          = local.azs
  single_nat_gateway           = var.single_nat_gateway
  create_elasticache_subnets   = var.enable_cache
  interface_endpoints          = local.interface_endpoints
  flow_log_kms_key_arn         = module.kms.logs_key_arn
  log_retention_days           = var.log_retention_days
  iam_permissions_boundary_arn = var.iam_permissions_boundary_arn
}

module "edge" {
  source = "./modules/edge"

  name                = local.name
  vpc_id              = module.network.vpc_id
  vpc_cidr_block      = module.network.vpc_cidr_block
  subnet_ids          = var.alb_internal ? module.network.private_subnet_ids : module.network.public_subnet_ids
  internal            = var.alb_internal
  ingress_cidrs       = var.alb_ingress_cidrs
  certificate_arn     = var.certificate_arn
  ssl_policy          = var.alb_ssl_policy
  target_port         = var.container_port
  health_check_path   = var.health_check_path
  deletion_protection = var.alb_deletion_protection
  enable_waf          = var.enable_waf
  waf_rate_limit      = var.waf_rate_limit
  route53_zone_id     = var.route53_zone_id
  domain_name         = var.domain_name
  logs_kms_key_arn    = module.kms.logs_key_arn
  log_retention_days  = var.log_retention_days
}

module "ecs" {
  source = "./modules/ecs"

  name                         = local.name
  logs_kms_key_arn             = module.kms.logs_key_arn
  log_retention_days           = var.log_retention_days
  iam_permissions_boundary_arn = var.iam_permissions_boundary_arn

  compute_mode                 = var.compute_mode
  fargate_spot_weight          = var.fargate_spot_weight
  managed_instances_vcpu       = var.managed_instances_vcpu
  managed_instances_memory_mib = var.managed_instances_memory_mib
  container_insights           = var.container_insights

  vpc_id                = module.network.vpc_id
  subnet_ids            = module.network.private_subnet_ids
  alb_security_group_id = module.edge.alb_security_group_id
  target_group_arn      = module.edge.target_group_arn

  container_image                    = var.container_image
  container_port                     = var.container_port
  container_user                     = var.container_user
  container_readonly_root_filesystem = var.container_readonly_root_filesystem
  container_environment              = var.container_environment
  container_secrets                  = var.container_secrets
  cpu_architecture                   = var.cpu_architecture
  task_cpu                           = var.task_cpu
  task_memory                        = var.task_memory

  desired_count            = var.desired_count
  autoscaling_max_capacity = var.autoscaling_max_capacity
  enable_execute_command   = var.enable_execute_command

  # Cache wiring (empty when enable_cache is false)
  additional_egress_rules = var.enable_cache ? {
    cache = {
      description                  = "Valkey (TLS) to the cache"
      from_port                    = 6379
      to_port                      = 6379
      referenced_security_group_id = module.cache[0].security_group_id
    }
  } : {}

  additional_task_iam_statements = var.enable_cache ? [module.cache[0].iam_connect_statement] : []

  additional_environment = var.enable_cache ? {
    CACHE_HOST     = module.cache[0].primary_endpoint
    CACHE_PORT     = tostring(module.cache[0].port)
    CACHE_TLS      = "true"
    CACHE_USERNAME = module.cache[0].app_user_name
    CACHE_AUTH     = "iam"
  } : {}
}

module "cache" {
  source = "./modules/cache"
  count  = var.enable_cache ? 1 : 0

  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.elasticache_subnet_ids
  allowed_security_group_ids = [module.ecs.security_group_id]
  engine_version             = var.cache_engine_version
  parameter_group_family     = var.cache_parameter_group_family
  node_type                  = var.cache_node_type
  num_nodes                  = var.cache_num_nodes
  app_access_string          = var.cache_access_string
  snapshot_retention_days    = var.cache_snapshot_retention_days
  data_kms_key_arn           = module.kms.data_key_arn
  logs_kms_key_arn           = module.kms.logs_key_arn
  log_retention_days         = var.log_retention_days
}

module "monitoring" {
  source = "./modules/monitoring"

  name                    = local.name
  kms_key_arn             = module.kms.logs_key_arn
  alarm_email             = var.alarm_email
  alb_arn_suffix          = module.edge.alb_arn_suffix
  target_group_arn_suffix = module.edge.target_group_arn_suffix
  ecs_cluster_name        = module.ecs.cluster_name
  ecs_service_name        = module.ecs.service_name
  cache_cluster_ids       = var.enable_cache ? module.cache[0].member_cluster_ids : []
}
