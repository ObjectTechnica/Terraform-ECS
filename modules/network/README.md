# network

VPC with public, private and optional ElastiCache subnets across 2-3 AZs (fixed layout inside a /16), a NAT gateway per AZ (or one shared), VPC flow logs for all traffic to a KMS-encrypted log group, a default security group with no rules, a free S3 gateway endpoint, and optional interface endpoints. Wraps `terraform-aws-modules/vpc/aws` 6.9.0.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_azs"></a> [azs](#input\_azs) | Availability Zone names to spread subnets across (2 or 3). | `list(string)` | n/a | yes |
| <a name="input_flow_log_kms_key_arn"></a> [flow_log_kms_key_arn](#input\_flow_log_kms_key_arn) | KMS key ARN for the VPC flow log group. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for network resources. | `string` | n/a | yes |
| <a name="input_vpc_cidr"></a> [vpc_cidr](#input\_vpc_cidr) | IPv4 CIDR block for the VPC. Must be /16 for the built-in subnet layout. | `string` | n/a | yes |
| <a name="input_create_elasticache_subnets"></a> [create_elasticache_subnets](#input\_create_elasticache_subnets) | Create dedicated subnets for ElastiCache. | `bool` | `true` | no |
| <a name="input_iam_permissions_boundary_arn"></a> [iam_permissions_boundary_arn](#input\_iam_permissions_boundary_arn) | Optional permissions boundary for the flow log IAM role. | `string` | `null` | no |
| <a name="input_interface_endpoints"></a> [interface_endpoints](#input\_interface_endpoints) | Interface VPC endpoint services to create (for example ecr.api, logs). Empty list creates none. The S3 gateway endpoint is always created. | `list(string)` | `[]` | no |
| <a name="input_log_retention_days"></a> [log_retention_days](#input\_log_retention_days) | Retention, in days, for the VPC flow log group. | `number` | `365` | no |
| <a name="input_single_nat_gateway"></a> [single_nat_gateway](#input\_single_nat_gateway) | Use one shared NAT gateway instead of one per AZ. | `bool` | `false` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_elasticache_subnet_ids"></a> [elasticache_subnet_ids](#output\_elasticache_subnet_ids) | ElastiCache subnet IDs (empty when create_elasticache_subnets is false). |
| <a name="output_nat_public_ips"></a> [nat_public_ips](#output\_nat_public_ips) | NAT gateway Elastic IPs. |
| <a name="output_private_subnet_ids"></a> [private_subnet_ids](#output\_private_subnet_ids) | Private subnet IDs. |
| <a name="output_public_subnet_ids"></a> [public_subnet_ids](#output\_public_subnet_ids) | Public subnet IDs. |
| <a name="output_vpc_cidr_block"></a> [vpc_cidr_block](#output\_vpc_cidr_block) | VPC IPv4 CIDR block. |
| <a name="output_vpc_endpoints"></a> [vpc_endpoints](#output\_vpc_endpoints) | Map of VPC endpoints created. |
| <a name="output_vpc_id"></a> [vpc_id](#output\_vpc_id) | VPC ID. |
<!-- END_TF_DOCS -->
