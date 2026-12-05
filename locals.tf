locals {
  name = "${var.project}-${var.environment}"

  partition  = data.aws_partition.current.partition
  dns_suffix = data.aws_partition.current.dns_suffix
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region

  azs = length(var.availability_zones) > 0 ? var.availability_zones : slice(sort(data.aws_availability_zones.available.names), 0, var.az_count)

  # Subnet layout inside var.vpc_cidr (default /16):
  #   private      /20 x az_count  (ECS tasks, interface endpoints)
  #   public       /24 x az_count  (ALB, NAT gateways)
  #   elasticache  /24 x az_count  (cache nodes)
  private_subnets     = [for i, _ in local.azs : cidrsubnet(var.vpc_cidr, 4, i)]
  public_subnets      = [for i, _ in local.azs : cidrsubnet(var.vpc_cidr, 8, 48 + i)]
  elasticache_subnets = [for i, _ in local.azs : cidrsubnet(var.vpc_cidr, 8, 64 + i)]

  container_name = "app"

  # Containers can't write to a read-only root filesystem, and ECS Exec
  # (SSM agent) needs to write. AWS doesn't support the two together, so
  # turning on ECS Exec (a break-glass setting) also makes the root filesystem
  # writable. See README > Operations.
  readonly_root_filesystem = var.enable_execute_command ? false : var.container_readonly_root_filesystem

  cache_user_name = "${local.name}-app"

  default_tags = merge(
    {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "ObjectTechnica/Terraform-ECS"
    },
    var.tags,
  )
}
