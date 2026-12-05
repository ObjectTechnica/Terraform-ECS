# monitoring

KMS-encrypted SNS topic (TLS-only publish, optional email subscription) and CloudWatch alarms for ALB 5xx, target 5xx, unhealthy targets, p99 latency, ECS CPU, and per-node cache CPU and memory.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_alb_arn_suffix"></a> [alb_arn_suffix](#input\_alb_arn_suffix) | ALB ARN suffix for the ALB alarms. | `string` | n/a | yes |
| <a name="input_ecs_cluster_name"></a> [ecs_cluster_name](#input\_ecs_cluster_name) | ECS cluster name for service alarms. | `string` | n/a | yes |
| <a name="input_ecs_service_name"></a> [ecs_service_name](#input\_ecs_service_name) | ECS service name for service alarms. | `string` | n/a | yes |
| <a name="input_kms_key_arn"></a> [kms_key_arn](#input\_kms_key_arn) | KMS key ARN for SNS topic encryption. Its policy must allow cloudwatch.<dns_suffix>. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for the SNS topic and alarms. | `string` | n/a | yes |
| <a name="input_target_group_arn_suffix"></a> [target_group_arn_suffix](#input\_target_group_arn_suffix) | Target group ARN suffix for target alarms. | `string` | n/a | yes |
| <a name="input_alarm_email"></a> [alarm_email](#input\_alarm_email) | Optional email address subscribed to the alarm topic. | `string` | `null` | no |
| <a name="input_cache_cluster_ids"></a> [cache_cluster_ids](#input\_cache_cluster_ids) | ElastiCache node IDs to alarm on. Empty creates no cache alarms. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alarm_topic_arn"></a> [alarm_topic_arn](#output\_alarm_topic_arn) | SNS topic receiving alarm notifications. |
<!-- END_TF_DOCS -->
