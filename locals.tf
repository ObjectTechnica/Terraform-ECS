locals {
  name = "${var.project}-${var.environment}"

  azs = length(var.availability_zones) > 0 ? var.availability_zones : slice(sort(data.aws_availability_zones.available.names), 0, var.az_count)

  # ECS Managed Instances hosts also need the ECS agent and SSM endpoints.
  managed_instances_endpoints = ["ecs", "ecs-agent", "ecs-telemetry", "ec2messages"]

  interface_endpoints = var.enable_vpc_interface_endpoints ? distinct(concat(
    var.vpc_interface_endpoints,
    var.compute_mode == "MANAGED_INSTANCES" ? local.managed_instances_endpoints : [],
  )) : []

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
