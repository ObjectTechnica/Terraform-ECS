output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "VPC IPv4 CIDR block."
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.vpc.private_subnets
}

output "elasticache_subnet_ids" {
  description = "ElastiCache subnet IDs (empty when create_elasticache_subnets is false)."
  value       = module.vpc.elasticache_subnets
}

output "nat_public_ips" {
  description = "NAT gateway Elastic IPs."
  value       = module.vpc.nat_public_ips
}

output "vpc_endpoints" {
  description = "Map of VPC endpoints created."
  value       = module.vpc_endpoints.endpoints
}
