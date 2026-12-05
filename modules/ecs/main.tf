################################################################################
# ECS cluster
################################################################################

locals {
  is_fargate = var.compute_mode == "FARGATE"

  # Every entry has the same shape so both compute modes produce the same type.
  fargate_strategy = tomap(merge(
    {
      FARGATE = {
        capacity_provider = "FARGATE"
        base              = 1
        weight            = 100 - var.fargate_spot_weight
      }
    },
    var.fargate_spot_weight > 0 ? {
      FARGATE_SPOT = {
        capacity_provider = "FARGATE_SPOT"
        base              = null
        weight            = var.fargate_spot_weight
      }
    } : {},
  ))
}

module "ecs_cluster" {
  #checkov:skip=CKV_AWS_65:Container Insights is set by var.container_insights (default "enhanced", which Checkov doesn't recognize).
  #checkov:skip=CKV_AWS_111:Module task-exec policy is not created (create_task_exec_iam_role = false).
  #checkov:skip=CKV_AWS_356:Module task-exec policy is not created (create_task_exec_iam_role = false).
  #checkov:skip=CKV2_AWS_5:Security group is attached to Managed Instances hosts when compute_mode = MANAGED_INSTANCES.
  source  = "terraform-aws-modules/ecs/aws//modules/cluster"
  version = "7.8.0"

  name = var.name

  setting = [
    {
      name  = "containerInsights"
      value = var.container_insights
    },
  ]

  # ECS Exec: session channel encrypted with the logs CMK, transcripts written
  # to a KMS-encrypted log group the module creates.
  configuration = {
    execute_command_configuration = {
      kms_key_id = var.logs_kms_key_arn
      logging    = "OVERRIDE"
      log_configuration = {
        cloud_watch_encryption_enabled = true
        cloud_watch_log_group_name     = "placeholder" # replaced by the module-created log group
      }
    }
  }

  cloudwatch_log_group_retention_in_days = var.log_retention_days
  cloudwatch_log_group_kms_key_id        = var.logs_kms_key_arn

  # The service module creates its own task execution role.
  create_task_exec_iam_role = false

  # Fargate capacity providers (always associated so you can switch modes).
  cluster_capacity_providers = ["FARGATE", "FARGATE_SPOT"]
  default_capacity_provider_strategy = local.is_fargate ? {
    for k, v in local.fargate_strategy : k => { base = v.base, weight = v.weight }
  } : {}

  # ECS Managed Instances (AWS-provisioned and patched EC2). In GovCloud these
  # boot in FIPS mode by default.
  capacity_providers = local.is_fargate ? null : {
    managed = {
      managed_instances_provider = {
        instance_launch_template = {
          instance_requirements = {
            instance_generations = ["current"]
            cpu_manufacturers    = var.cpu_architecture == "ARM64" ? ["amazon-web-services"] : ["intel", "amd"]
            vcpu_count           = var.managed_instances_vcpu
            memory_mib           = var.managed_instances_memory_mib
          }

          network_configuration = {
            subnets = var.subnet_ids
          }

          storage_configuration = {
            storage_size_gib = 30
          }
        }
      }
    }
  }

  infrastructure_iam_role_permissions_boundary = var.iam_permissions_boundary_arn
  node_iam_role_permissions_boundary           = var.iam_permissions_boundary_arn

  # Security group for Managed Instances hosts (created only in that mode).
  vpc_id = var.vpc_id
  security_group_ingress_rules = {
    alb = {
      description                  = "Service port from the ALB"
      from_port                    = var.container_port
      to_port                      = var.container_port
      ip_protocol                  = "tcp"
      referenced_security_group_id = var.alb_security_group_id
    }
  }
  security_group_egress_rules = {
    https = {
      description = "HTTPS to AWS APIs and image registries"
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
}

################################################################################
# ECS service and task definition
################################################################################

data "aws_partition" "current" {}

locals {
  partition = data.aws_partition.current.partition

  # AWS doesn't support ECS Exec with a read-only root filesystem (the SSM
  # agent needs to write), so turning on break-glass Exec makes it writable.
  readonly_root_filesystem = var.enable_execute_command ? false : var.container_readonly_root_filesystem

  # ECS Exec needs to decrypt the session channel and write transcripts.
  exec_statements = var.enable_execute_command ? [
    {
      sid       = "EcsExecKms"
      actions   = ["kms:Decrypt"]
      resources = [var.logs_kms_key_arn]
    },
    {
      sid       = "EcsExecLogs"
      actions   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
      resources = ["${module.ecs_cluster.cloudwatch_log_group_arn}:*"]
    },
    {
      sid       = "EcsExecLogGroups"
      actions   = ["logs:DescribeLogGroups"]
      resources = ["*"]
    },
  ] : []

  tasks_iam_statements = concat(var.additional_task_iam_statements, local.exec_statements)
}

module "ecs_service" {
  #checkov:skip=CKV_AWS_111:Task-exec policy mirrors AmazonECSTaskExecutionRolePolicy; ecr:GetAuthorizationToken and logs:CreateLogStream require "*". Secrets are scoped to exact ARNs.
  #checkov:skip=CKV_AWS_356:Task-exec policy mirrors AmazonECSTaskExecutionRolePolicy; ecr:GetAuthorizationToken requires "*".
  #checkov:skip=CKV_AWS_97:The task definition defines no EFS volumes.
  #checkov:skip=CKV2_AWS_5:Security group is attached to the service's awsvpc network configuration.
  source  = "terraform-aws-modules/ecs/aws//modules/service"
  version = "7.8.0"

  name        = var.name
  cluster_arn = module.ecs_cluster.arn

  # Compute
  requires_compatibilities = local.is_fargate ? ["FARGATE"] : ["MANAGED_INSTANCES"]
  launch_type              = local.is_fargate ? "FARGATE" : "EC2"
  capacity_provider_strategy = local.is_fargate ? local.fargate_strategy : tomap({
    managed = {
      capacity_provider = module.ecs_cluster.capacity_providers["managed"].name
      base              = null
      weight            = 100
    }
  })

  cpu    = var.task_cpu
  memory = var.task_memory
  runtime_platform = {
    cpu_architecture        = var.cpu_architecture
    operating_system_family = "LINUX"
  }

  # Deployment safety
  desired_count                      = var.desired_count
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  deployment_circuit_breaker = {
    enable   = true
    rollback = true
  }
  health_check_grace_period_seconds = 60
  availability_zone_rebalancing     = "ENABLED"

  # Tag propagation for cost allocation
  enable_ecs_managed_tags = true
  propagate_tags          = "SERVICE"

  enable_execute_command = var.enable_execute_command

  # Target-tracking autoscaling on CPU and memory (module defaults)
  enable_autoscaling       = true
  autoscaling_min_capacity = var.desired_count
  autoscaling_max_capacity = var.autoscaling_max_capacity

  container_definitions = {
    (var.container_name) = {
      image     = var.container_image
      essential = true
      user      = var.container_user

      portMappings = [
        {
          name          = var.container_name
          containerPort = var.container_port
          hostPort      = var.container_port
          protocol      = "tcp"
        },
      ]

      readonlyRootFilesystem = local.readonly_root_filesystem

      linuxParameters = {
        initProcessEnabled = true
        capabilities = {
          add  = []
          drop = ["ALL"]
        }
      }

      environment = [
        for k, v in merge(var.container_environment, var.additional_environment) : { name = k, value = v }
      ]

      secrets = [
        for k, v in var.container_secrets : { name = k, valueFrom = v }
      ]

      # awslogs driver to a KMS-encrypted log group
      enable_cloudwatch_logging              = true
      create_cloudwatch_log_group            = true
      cloudwatch_log_group_retention_in_days = var.log_retention_days
      cloudwatch_log_group_kms_key_id        = var.logs_kms_key_arn
    }
  }

  load_balancer = {
    app = {
      target_group_arn = var.target_group_arn
      container_name   = var.container_name
      container_port   = var.container_port
    }
  }

  # Networking: private subnets only, no public IPs
  subnet_ids       = var.subnet_ids
  assign_public_ip = false

  security_group_ingress_rules = {
    alb = {
      description                  = "Service port from the ALB"
      from_port                    = var.container_port
      to_port                      = var.container_port
      ip_protocol                  = "tcp"
      referenced_security_group_id = var.alb_security_group_id
    }
  }

  security_group_egress_rules = merge(
    {
      https = {
        description = "HTTPS to AWS APIs and image registries"
        from_port   = 443
        to_port     = 443
        ip_protocol = "tcp"
        cidr_ipv4   = "0.0.0.0/0"
      }
    },
    var.additional_egress_rules,
  )

  # IAM: least-privilege roles, optional permissions boundary
  task_exec_secret_arns    = [for v in values(var.container_secrets) : v if startswith(v, "arn:${local.partition}:secretsmanager:")]
  task_exec_ssm_param_arns = [for v in values(var.container_secrets) : v if startswith(v, "arn:${local.partition}:ssm:")]

  task_exec_iam_role_permissions_boundary      = var.iam_permissions_boundary_arn
  tasks_iam_role_permissions_boundary          = var.iam_permissions_boundary_arn
  infrastructure_iam_role_permissions_boundary = var.iam_permissions_boundary_arn
  iam_role_permissions_boundary                = var.iam_permissions_boundary_arn

  tasks_iam_role_statements = length(local.tasks_iam_statements) > 0 ? local.tasks_iam_statements : null
}
