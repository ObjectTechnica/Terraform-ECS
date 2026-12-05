# cache

ElastiCache for Valkey replication group: Multi-AZ with automatic failover, TLS required, KMS at rest, IAM authentication (default user disabled), daily snapshots, and slow/engine logs to KMS-encrypted log groups. The `iam_connect_statement` output plugs straight into the ECS module's `additional_task_iam_statements`. Wraps `terraform-aws-modules/elasticache/aws` 1.11.2.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_data_kms_key_arn"></a> [data_kms_key_arn](#input\_data_kms_key_arn) | KMS key ARN for encryption at rest. | `string` | n/a | yes |
| <a name="input_logs_kms_key_arn"></a> [logs_kms_key_arn](#input\_logs_kms_key_arn) | KMS key ARN for the slow and engine log groups. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name prefix. The replication group ID is NAME-cache (40 characters max). | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet_ids](#input\_subnet_ids) | Subnets for the cache subnet group (one per AZ). | `list(string)` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc_id](#input\_vpc_id) | VPC ID for the cache security group. | `string` | n/a | yes |
| <a name="input_allowed_security_group_ids"></a> [allowed_security_group_ids](#input\_allowed_security_group_ids) | Client security groups allowed to connect on port 6379. | `list(string)` | `[]` | no |
| <a name="input_app_access_string"></a> [app_access_string](#input\_app_access_string) | Valkey ACL access string for the IAM-authenticated application user. | `string` | `"on ~* +@all -@dangerous"` | no |
| <a name="input_engine_version"></a> [engine_version](#input\_engine_version) | Valkey engine version. | `string` | `"8.2"` | no |
| <a name="input_log_retention_days"></a> [log_retention_days](#input\_log_retention_days) | Retention, in days, for cache log groups. | `number` | `365` | no |
| <a name="input_node_type"></a> [node_type](#input\_node_type) | Cache node type. | `string` | `"cache.t4g.small"` | no |
| <a name="input_num_nodes"></a> [num_nodes](#input\_num_nodes) | Number of nodes (1 primary + replicas). At least 2 for Multi-AZ failover. | `number` | `2` | no |
| <a name="input_parameter_group_family"></a> [parameter_group_family](#input\_parameter_group_family) | Parameter group family matching engine_version (valkey8 or valkey9). | `string` | `"valkey8"` | no |
| <a name="input_snapshot_retention_days"></a> [snapshot_retention_days](#input\_snapshot_retention_days) | Days to keep automatic snapshots (0 disables backups). | `number` | `7` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_app_user_name"></a> [app_user_name](#output\_app_user_name) | IAM-authenticated user name for the application. |
| <a name="output_iam_connect_statement"></a> [iam_connect_statement](#output\_iam_connect_statement) | IAM statement granting elasticache:Connect as the application user. Add it to the client's task role. |
| <a name="output_member_cluster_ids"></a> [member_cluster_ids](#output\_member_cluster_ids) | Node (cache cluster) IDs, used as CloudWatch dimensions. |
| <a name="output_port"></a> [port](#output\_port) | Cache port. |
| <a name="output_primary_endpoint"></a> [primary_endpoint](#output\_primary_endpoint) | Primary endpoint address (TLS). |
| <a name="output_reader_endpoint"></a> [reader_endpoint](#output\_reader_endpoint) | Reader endpoint address (TLS). |
| <a name="output_replication_group_id"></a> [replication_group_id](#output\_replication_group_id) | Replication group ID. |
| <a name="output_security_group_id"></a> [security_group_id](#output\_security_group_id) | Cache security group ID. |
<!-- END_TF_DOCS -->
