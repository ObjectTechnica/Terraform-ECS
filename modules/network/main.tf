################################################################################
# VPC: 3-tier subnets across AZs, NAT per AZ, flow logs, locked-down defaults
################################################################################

locals {
  # Subnet layout inside var.vpc_cidr (/16):
  #   private      /20 per AZ  (ECS tasks, interface endpoints)
  #   public       /24 per AZ  (ALB, NAT gateways)
  #   elasticache  /24 per AZ  (cache nodes)
  private_subnets     = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 4, i)]
  public_subnets      = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 8, 48 + i)]
  elasticache_subnets = [for i, _ in var.azs : cidrsubnet(var.vpc_cidr, 8, 64 + i)]
}

module "vpc" {
  #checkov:skip=CKV2_AWS_12:Default security group is managed with no ingress or egress rules (manage_default_security_group).
  #checkov:skip=CKV2_AWS_11:Flow logs are enabled (enable_flow_log = true); Checkov loses the link through nested modules.
  #checkov:skip=CKV2_AWS_19:The EIPs are attached to the NAT gateways, not EC2 instances.
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.9.0"

  name = var.name
  cidr = var.vpc_cidr
  azs  = var.azs

  public_subnets      = local.public_subnets
  private_subnets     = local.private_subnets
  elasticache_subnets = var.create_elasticache_subnets ? local.elasticache_subnets : []

  # The ElastiCache module creates its own subnet group.
  create_elasticache_subnet_group = false

  enable_dns_hostnames = true
  enable_dns_support   = true

  # Nothing in the public subnets should get a public IP unless asked for.
  map_public_ip_on_launch = false

  enable_nat_gateway     = true
  single_nat_gateway     = var.single_nat_gateway
  one_nat_gateway_per_az = !var.single_nat_gateway

  # Default security group: no ingress or egress rules (CIS 5.4).
  manage_default_security_group  = true
  default_security_group_ingress = []
  default_security_group_egress  = []

  # VPC flow logs: all traffic, KMS-encrypted CloudWatch Logs.
  enable_flow_log                                 = true
  flow_log_traffic_type                           = "ALL"
  flow_log_max_aggregation_interval               = 60
  create_flow_log_cloudwatch_log_group            = true
  create_flow_log_cloudwatch_iam_role             = true
  flow_log_cloudwatch_log_group_retention_in_days = var.log_retention_days
  flow_log_cloudwatch_log_group_kms_key_id        = var.flow_log_kms_key_arn
  vpc_flow_log_permissions_boundary               = var.iam_permissions_boundary_arn
}

################################################################################
# VPC endpoints: keep AWS API traffic on the AWS network (PrivateLink)
################################################################################

locals {
  vpc_endpoints = merge(
    {
      # Gateway endpoint (no hourly charge). Also carries ECR image layers.
      s3 = {
        service         = "s3"
        service_type    = "Gateway"
        route_table_ids = module.vpc.private_route_table_ids
        tags            = { Name = "${var.name}-s3" }
      }
    },
    {
      for svc in var.interface_endpoints : replace(svc, ".", "_") => {
        service             = svc
        private_dns_enabled = true
        subnet_ids          = module.vpc.private_subnets
        tags                = { Name = "${var.name}-${svc}" }
      }
    },
  )
}

module "vpc_endpoints" {
  #checkov:skip=CKV2_AWS_5:Security group is attached to the interface endpoints by the module.
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "6.9.0"

  vpc_id = module.vpc.vpc_id

  create_security_group      = length(var.interface_endpoints) > 0
  security_group_name_prefix = "${var.name}-vpce-"
  security_group_description = "HTTPS from inside the VPC to interface endpoints"
  security_group_rules = {
    ingress_https = {
      description = "HTTPS from the VPC"
      cidr_blocks = [module.vpc.vpc_cidr_block]
    }
  }

  endpoints = local.vpc_endpoints
}
