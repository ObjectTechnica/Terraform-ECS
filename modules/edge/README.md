# edge

Internet-facing or internal Application Load Balancer: HTTP redirects to HTTPS, FIPS + post-quantum TLS policy, invalid-header dropping, access and connection logs to a TLS-only, versioned S3 bucket (SSE-S3, the only encryption ALB log delivery supports), AWS WAF (IP reputation, common rule set, known bad inputs, per-IP rate limit) with redacted KMS-encrypted logs, and an optional Route 53 alias. Wraps `terraform-aws-modules/alb/aws` 10.5.1 and `terraform-aws-modules/s3-bucket/aws` 5.18.0.

Used by the root module in this repository; see the [root README](../../README.md) for how the modules fit together.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_certificate_arn"></a> [certificate_arn](#input\_certificate_arn) | ACM certificate ARN for the HTTPS listener. | `string` | n/a | yes |
| <a name="input_logs_kms_key_arn"></a> [logs_kms_key_arn](#input\_logs_kms_key_arn) | KMS key ARN for the WAF log group. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for edge resources. | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet_ids](#input\_subnet_ids) | Subnets for the ALB: public subnets when internet-facing, private when internal. | `list(string)` | n/a | yes |
| <a name="input_target_port"></a> [target_port](#input\_target_port) | Port the targets (ECS tasks) listen on. | `number` | n/a | yes |
| <a name="input_vpc_cidr_block"></a> [vpc_cidr_block](#input\_vpc_cidr_block) | VPC CIDR. ALB egress is limited to target_port inside this range. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc_id](#input\_vpc_id) | VPC ID for the ALB and its security group. | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion_protection](#input\_deletion_protection) | Enable ALB deletion protection. | `bool` | `true` | no |
| <a name="input_domain_name"></a> [domain_name](#input\_domain_name) | Optional DNS name for the alias record. | `string` | `null` | no |
| <a name="input_enable_waf"></a> [enable_waf](#input\_enable_waf) | Create and attach an AWS WAF web ACL. | `bool` | `true` | no |
| <a name="input_health_check_path"></a> [health_check_path](#input\_health_check_path) | HTTP path for target health checks. | `string` | `"/"` | no |
| <a name="input_ingress_cidrs"></a> [ingress_cidrs](#input\_ingress_cidrs) | IPv4 CIDRs allowed to reach the ALB on 80/443. | `list(string)` | `["0.0.0.0/0"]` | no |
| <a name="input_internal"></a> [internal](#input\_internal) | Create an internal ALB instead of an internet-facing one. | `bool` | `false` | no |
| <a name="input_log_retention_days"></a> [log_retention_days](#input\_log_retention_days) | Retention, in days, for WAF logs and ALB log objects in S3. | `number` | `365` | no |
| <a name="input_route53_zone_id"></a> [route53_zone_id](#input\_route53_zone_id) | Optional hosted zone ID for an alias record. | `string` | `null` | no |
| <a name="input_ssl_policy"></a> [ssl_policy](#input\_ssl_policy) | TLS security policy for the HTTPS listener. | `string` | `"ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09"` | no |
| <a name="input_waf_rate_limit"></a> [waf_rate_limit](#input\_waf_rate_limit) | Requests per 5-minute window allowed from one IP before WAF blocks it. | `number` | `2000` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alb_arn"></a> [alb_arn](#output\_alb_arn) | ALB ARN. |
| <a name="output_alb_arn_suffix"></a> [alb_arn_suffix](#output\_alb_arn_suffix) | ALB ARN suffix (CloudWatch dimension). |
| <a name="output_alb_dns_name"></a> [alb_dns_name](#output\_alb_dns_name) | ALB DNS name. |
| <a name="output_alb_security_group_id"></a> [alb_security_group_id](#output\_alb_security_group_id) | ALB security group ID (reference it from target security groups). |
| <a name="output_alb_zone_id"></a> [alb_zone_id](#output\_alb_zone_id) | ALB hosted zone ID. |
| <a name="output_logs_bucket_id"></a> [logs_bucket_id](#output\_logs_bucket_id) | S3 bucket receiving ALB access and connection logs. |
| <a name="output_target_group_arn"></a> [target_group_arn](#output\_target_group_arn) | ARN of the target group for the ECS service. |
| <a name="output_target_group_arn_suffix"></a> [target_group_arn_suffix](#output\_target_group_arn_suffix) | Target group ARN suffix (CloudWatch dimension). |
| <a name="output_url"></a> [url](#output\_url) | HTTPS URL of the application. |
| <a name="output_web_acl_arn"></a> [web_acl_arn](#output\_web_acl_arn) | WAF web ACL ARN (null when enable_waf is false). |
<!-- END_TF_DOCS -->
