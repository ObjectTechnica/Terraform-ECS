# ecs

ECS cluster and a load-balanced service on Fargate (optional Spot mix) or ECS Managed Instances. Container Insights, break-glass ECS Exec (KMS-encrypted, logged), deployment circuit breaker with rollback, CPU/memory target-tracking autoscaling, read-only root filesystem, all Linux capabilities dropped, secrets by exact ARN, KMS-encrypted logs. Has no dependency on any particular data store: other modules plug in through `additional_egress_rules`, `additional_task_iam_statements` and `additional_environment`. Wraps `terraform-aws-modules/ecs/aws` 7.8.0.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_alb_security_group_id"></a> [alb_security_group_id](#input\_alb_security_group_id) | Security group ID of the load balancer allowed to reach the container port. | `string` | n/a | yes |
| <a name="input_container_image"></a> [container_image](#input\_container_image) | Container image, preferably pinned by digest. | `string` | n/a | yes |
| <a name="input_container_port"></a> [container_port](#input\_container_port) | Port the container listens on. | `number` | n/a | yes |
| <a name="input_logs_kms_key_arn"></a> [logs_kms_key_arn](#input\_logs_kms_key_arn) | KMS key ARN for log groups and the ECS Exec session channel. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name for the cluster, service and task family. | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet_ids](#input\_subnet_ids) | Private subnet IDs for tasks (and Managed Instances hosts). | `list(string)` | n/a | yes |
| <a name="input_target_group_arn"></a> [target_group_arn](#input\_target_group_arn) | Target group ARN the service registers tasks with. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc_id](#input\_vpc_id) | VPC ID (used for the Managed Instances security group). | `string` | n/a | yes |
| <a name="input_additional_egress_rules"></a> [additional_egress_rules](#input\_additional_egress_rules) | Extra egress rules for the service security group (for example to a cache), merged with the default HTTPS egress. | `map(object({description = optional(string), from_port = optional(number), to_port = optional(number), ip_protocol = optional(string, "tcp"), cidr_ipv4 = optional(string), referenced_security_group_id = optional(string)}))` | `{}` | no |
| <a name="input_additional_environment"></a> [additional_environment](#input\_additional_environment) | Environment variables supplied by other modules (for example cache connection details). | `map(string)` | `{}` | no |
| <a name="input_additional_task_iam_statements"></a> [additional_task_iam_statements](#input\_additional_task_iam_statements) | Extra IAM statements for the task role (for example elasticache:Connect). | `list(object({sid = optional(string), actions = list(string), resources = list(string)}))` | `[]` | no |
| <a name="input_autoscaling_max_capacity"></a> [autoscaling_max_capacity](#input\_autoscaling_max_capacity) | Maximum number of tasks. | `number` | `10` | no |
| <a name="input_compute_mode"></a> [compute_mode](#input\_compute_mode) | FARGATE or MANAGED_INSTANCES. | `string` | `"FARGATE"` | no |
| <a name="input_container_environment"></a> [container_environment](#input\_container_environment) | Plain-text environment variables. | `map(string)` | `{}` | no |
| <a name="input_container_insights"></a> [container_insights](#input\_container_insights) | Container Insights level: enhanced, enabled or disabled. | `string` | `"enhanced"` | no |
| <a name="input_container_name"></a> [container_name](#input\_container_name) | Name of the application container. | `string` | `"app"` | no |
| <a name="input_container_readonly_root_filesystem"></a> [container_readonly_root_filesystem](#input\_container_readonly_root_filesystem) | Mount the root filesystem read-only (forced to false while enable_execute_command is true). | `bool` | `true` | no |
| <a name="input_container_secrets"></a> [container_secrets](#input\_container_secrets) | Map of env var name to Secrets Manager or SSM SecureString ARN. | `map(string)` | `{}` | no |
| <a name="input_container_user"></a> [container_user](#input\_container_user) | Optional UID[:GID] to run the container as. | `string` | `null` | no |
| <a name="input_cpu_architecture"></a> [cpu_architecture](#input\_cpu_architecture) | X86_64 or ARM64. | `string` | `"X86_64"` | no |
| <a name="input_desired_count"></a> [desired_count](#input\_desired_count) | Initial number of tasks and the autoscaling minimum. | `number` | `2` | no |
| <a name="input_enable_execute_command"></a> [enable_execute_command](#input\_enable_execute_command) | Break-glass ECS Exec access. Also makes the root filesystem writable. | `bool` | `false` | no |
| <a name="input_fargate_spot_weight"></a> [fargate_spot_weight](#input\_fargate_spot_weight) | Percentage (0-100) of tasks above the base of 1 placed on Fargate Spot. | `number` | `0` | no |
| <a name="input_iam_permissions_boundary_arn"></a> [iam_permissions_boundary_arn](#input\_iam_permissions_boundary_arn) | Optional permissions boundary for every IAM role the module creates. | `string` | `null` | no |
| <a name="input_log_retention_days"></a> [log_retention_days](#input\_log_retention_days) | Retention, in days, for container and ECS Exec log groups. | `number` | `365` | no |
| <a name="input_managed_instances_memory_mib"></a> [managed_instances_memory_mib](#input\_managed_instances_memory_mib) | Memory range, in MiB, for ECS Managed Instances. | `object({min = number, max = number})` | `{"min": 1024, "max": 8192}` | no |
| <a name="input_managed_instances_vcpu"></a> [managed_instances_vcpu](#input\_managed_instances_vcpu) | vCPU range for ECS Managed Instances. | `object({min = number, max = number})` | `{"min": 1, "max": 4}` | no |
| <a name="input_task_cpu"></a> [task_cpu](#input\_task_cpu) | Task-level CPU units (1 vCPU = 1024). | `number` | `512` | no |
| <a name="input_task_memory"></a> [task_memory](#input\_task_memory) | Task-level memory in MiB. | `number` | `1024` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cluster_arn"></a> [cluster_arn](#output\_cluster_arn) | ECS cluster ARN. |
| <a name="output_cluster_name"></a> [cluster_name](#output\_cluster_name) | ECS cluster name. |
| <a name="output_exec_log_group_name"></a> [exec_log_group_name](#output\_exec_log_group_name) | Log group that receives ECS Exec session transcripts. |
| <a name="output_security_group_id"></a> [security_group_id](#output\_security_group_id) | Security group ID attached to the service's tasks. |
| <a name="output_service_name"></a> [service_name](#output\_service_name) | ECS service name. |
| <a name="output_task_execution_role_arn"></a> [task_execution_role_arn](#output\_task_execution_role_arn) | IAM role ECS uses to pull images, fetch secrets and write logs. |
| <a name="output_task_role_arn"></a> [task_role_arn](#output\_task_role_arn) | IAM role the application containers run as. |
<!-- END_TF_DOCS -->
