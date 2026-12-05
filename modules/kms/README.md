# kms

Two customer-managed KMS keys with annual rotation: `logs` (CloudWatch Logs, ECS Exec, SNS; the key policy allows the CloudWatch Logs and CloudWatch alarm service principals) and `data` (application data at rest). Partition-aware for commercial and GovCloud.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_name"></a> [name](#input\_name) | Name prefix for the keys and aliases. | `string` | n/a | yes |
| <a name="input_deletion_window_in_days"></a> [deletion_window_in_days](#input\_deletion_window_in_days) | Waiting period before a scheduled key deletion completes. | `number` | `30` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_data_key_arn"></a> [data_key_arn](#output\_data_key_arn) | ARN of the CMK for application data at rest. |
| <a name="output_logs_key_arn"></a> [logs_key_arn](#output\_logs_key_arn) | ARN of the CMK for CloudWatch Logs, ECS Exec and SNS. |
<!-- END_TF_DOCS -->
