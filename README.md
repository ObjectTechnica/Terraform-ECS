# Terraform-ECS

A production-ready container platform on Amazon ECS, written to the current
[AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
and to the security controls expected in regulated environments (FedRAMP /
NIST 800-53). It deploys to **AWS commercial and AWS GovCloud (US)** from the
same code.

```mermaid
flowchart LR
  user((Clients)) -->|HTTPS 443<br/>TLS 1.3/1.2 FIPS + PQ| waf[AWS WAF]
  waf --> alb[Application Load Balancer<br/>public subnets]
  alb -->|container port| ecs[ECS service<br/>Fargate or Managed Instances<br/>private subnets]
  ecs -->|TLS 6379, IAM auth| cache[(ElastiCache for Valkey<br/>Multi-AZ)]
  ecs -->|PrivateLink| vpce[VPC endpoints<br/>ECR, Logs, KMS, SSM, Secrets Manager, STS, S3]
  ecs -->|egress| nat[NAT gateway per AZ]
  alb -.->|access + connection logs| s3[(S3 log bucket)]
  ecs -.-> cw[CloudWatch Logs / Container Insights<br/>KMS-encrypted]
  cw -.-> sns[Alarms -> SNS]
```

## What's deployed

| Area | Resources |
|------|-----------|
| Network | VPC across 2-3 AZs; public, private and cache subnets; a NAT gateway per AZ; VPC flow logs (all traffic, KMS-encrypted); default security group locked down; S3 gateway endpoint and interface endpoints for AWS APIs |
| Edge | Internet-facing (or internal) ALB, HTTP to HTTPS redirect, FIPS + post-quantum TLS policy, invalid-header dropping, access and connection logs to S3, AWS WAF (IP reputation, common rule set, known bad inputs/Log4j, per-IP rate limit) with redacted, KMS-encrypted logs, optional Route 53 alias |
| Compute | ECS cluster with Container Insights (enhanced); service on Fargate (optional Fargate Spot mix) or ECS Managed Instances; deployment circuit breaker with rollback; target-tracking autoscaling on CPU and memory; AZ rebalancing |
| Container hardening | Private subnets only, no public IPs; read-only root filesystem; all Linux capabilities dropped; init process; secrets injected from Secrets Manager / SSM by exact ARN; KMS-encrypted log group |
| Data | ElastiCache for Valkey: Multi-AZ with automatic failover, TLS required, KMS at rest, IAM authentication (no static passwords), default user disabled, daily snapshots, slow and engine logs |
| Keys | Two customer-managed KMS keys with annual rotation: `logs` (CloudWatch Logs, ECS Exec, SNS) and `data` (cache) |
| Observability | KMS-encrypted SNS topic; alarms for ALB 5xx, target 5xx, unhealthy targets, p99 latency, ECS CPU, cache CPU and memory |
| Supply chain | GitHub Actions: `terraform fmt`/`validate`, tflint (AWS ruleset), Checkov, Trivy and Gitleaks, with every action pinned to a commit SHA and SARIF results sent to code scanning |

See [docs/WELL-ARCHITECTED.md](docs/WELL-ARCHITECTED.md) for how each control
maps to Well-Architected best practices and NIST 800-53 controls.

## Repository layout

The root module wires together six local child modules. Each has its own
README with inputs and outputs.

```text
.
├── main.tf              # composes the modules below
├── variables.tf         # all user-facing inputs
├── outputs.tf
├── providers.tf / versions.tf / backend.tf / data.tf / locals.tf
└── modules/
    ├── kms/             # logs + data CMKs, partition-aware key policies
    ├── network/         # VPC, subnets, NAT, flow logs, VPC endpoints
    ├── edge/            # ALB, WAF, ALB log bucket, optional Route 53 alias
    ├── ecs/             # cluster, service, task definition, autoscaling, ECS Exec
    ├── cache/           # ElastiCache for Valkey, IAM-auth users
    └── monitoring/      # SNS topic and CloudWatch alarms
```

| Module | Depends on | Notes |
|--------|------------|-------|
| [kms](modules/kms) | none | Keys every other module encrypts with |
| [network](modules/network) | kms | |
| [edge](modules/edge) | network, kms | |
| [ecs](modules/ecs) | network, edge, kms | Has no dependency on a data store; extra egress rules, IAM statements and environment variables are passed in |
| [cache](modules/cache) | network, ecs (client SG), kms | Optional (`enable_cache`); its `iam_connect_statement` output feeds the ECS module |
| [monitoring](modules/monitoring) | edge, ecs, cache, kms | |

The child modules work on their own too. For example, to run a second
service in the same VPC, call `./modules/ecs` again with a different `name`
and target group.

## Changes from the 2018 version

The original repo had two parallel Terraform 0.11 stacks (`schema/` and
`Re-Factor/`) on AWS provider 1.x. Both are replaced by this single root module.

| 2018 | Now |
|------|-----|
| Terraform 0.11 syntax, provider `~> 1.15` | Terraform >= 1.10, AWS provider 6.x, pinned registry modules |
| Hard-coded AMIs, launch configurations, EC2 container instances | Fargate by default; ECS Managed Instances (AWS-patched EC2) as an option |
| SSH bastion open to `0.0.0.0/0`, key pairs | No bastion and no SSH. Break-glass access through ECS Exec (SSM, KMS-encrypted, logged) |
| Security groups allowing all TCP from `0.0.0.0/0`; Redis open to `0.0.0.0/0` | Least-privilege, security-group-referenced rules only |
| Redis with no encryption or auth | Valkey with TLS required, KMS at rest, IAM auth |
| `ELBSecurityPolicy-2016-08` (TLS 1.0) | `ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09` |
| Port 80 forwarded to the app | Port 80 redirects to 443 |
| No logging, no encryption keys, no alarms | Flow logs, ALB logs, WAF logs, Container Insights, KMS everywhere, alarms |
| `arn:aws` assumptions | Partition-aware (`aws` and `aws-us-gov`), FIPS endpoints |
| Hand-edited backend block | Partial S3 backend with native locking (`use_lockfile`) and encryption |

## Prerequisites

- Terraform >= 1.10 and AWS credentials for the target account (IAM Identity
  Center / SSO profiles work well).
- An S3 bucket for state (versioned, SSE-KMS, Block Public Access, TLS-only).
- An ACM certificate in the target region for your domain.
- A container image, preferably in ECR and pinned by digest.

## Usage

```bash
cp backend.hcl.example backend.hcl            # fill in your state bucket
cp terraform.tfvars.example terraform.tfvars  # fill in certificate and image

terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
```

For a cheaper non-production stack, set `single_nat_gateway = true`,
`fargate_spot_weight = 50`, `enable_vpc_interface_endpoints = false` and
`alb_deletion_protection = false`.

## GovCloud

Set `region = "us-gov-west-1"` (or `us-gov-east-1`) and use GovCloud
credentials, a GovCloud ACM certificate and an image registry reachable from
GovCloud. Nothing else changes: ARNs, service principals and ELB log-delivery
accounts are derived from the partition. ECS Managed Instances boot in FIPS
mode by default in GovCloud.

## FIPS

`use_fips_endpoint = true` (default) sends every AWS API call to its FIPS
140-validated endpoint. Application Auto Scaling has no `-fips` hostname, so
the provider pins it to the regional endpoint, which is FIPS-validated in
GovCloud. If you deploy to a commercial region outside the US or Canada, most
services have no FIPS endpoints and you need `use_fips_endpoint = false`.

The ALB listener uses a FIPS + hybrid post-quantum TLS policy. KMS keys are
backed by FIPS 140-3 Level 3 HSMs.

## Operations

**Shell access (break-glass).** `enable_execute_command` is off by default.
To debug a running task, set it to `true` and apply. Sessions are encrypted with
the `logs` KMS key and transcripts are written to the cluster's log group. AWS
doesn't support ECS Exec with a read-only root filesystem, so turning it on
also makes the root filesystem writable. Turn it back off when you're done.
The `ecs_exec_command` output shows the CLI syntax.

**Cache authentication.** The app connects to Valkey over TLS as the IAM user in
`CACHE_USERNAME`, signing a short-lived token with the task role's credentials
(`elasticache:Connect` is already granted). Connection details are injected as
`CACHE_HOST`, `CACHE_PORT`, `CACHE_TLS`, `CACHE_USERNAME` and `CACHE_AUTH`. See
[Authenticating with IAM](https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/auth-iam.html).

**Secrets.** Put secret ARNs in `container_secrets`. The task execution role
gets read access to exactly those ARNs. If a secret is encrypted with a
customer-managed KMS key, also allow `kms:Decrypt` on that key for the
execution role.

**End-to-end TLS.** The ALB terminates TLS and forwards HTTP to tasks inside
the VPC. If your authorization boundary requires encryption all the way to the
container (SC-8), serve TLS from the container and change the target group
protocol and health check to HTTPS.

## Cost levers (FinOps)

| Lever | Effect |
|-------|--------|
| `fargate_spot_weight` | Share of tasks above the first on Fargate Spot (up to about 70% cheaper; tasks can be interrupted) |
| `cpu_architecture = "ARM64"` | Graviton: better price-performance and lower energy use (image must support arm64) |
| `single_nat_gateway` | One NAT gateway instead of one per AZ (dev only) |
| `enable_vpc_interface_endpoints` | Each interface endpoint bills per AZ-hour; the S3 gateway endpoint is free and stays on |
| `cache_node_type` | Defaults to Graviton `cache.t4g.small` |
| `log_retention_days` | Default 365; lower it for non-production |
| Tags | `Project`, `Environment`, `ManagedBy`, plus anything in `tags`, are applied to every resource and propagated to tasks for cost allocation |

## Estimated monthly cost

On-demand list prices checked December 2026, before taxes, credits and
Savings Plans, at low traffic (about 5M requests a month in prod):

| Scenario | us-west-2 | GovCloud (us-gov-west-1) |
|----------|-----------|--------------------------|
| Prod defaults (3 AZs, NAT per AZ, 8 interface endpoints, 2 tasks, 2 cache nodes) | ~$432 | ~$468 |
| Dev (2 AZs, one NAT, no interface endpoints, 1 of 2 tasks on Spot) | ~$147 | ~$166 |

Fixed hourly charges make up most of the cost at low traffic. The largest
lines in prod are the interface endpoints (8 x 3 AZs, about $175), the NAT
gateways (about $99), the cache (about $37) and Fargate (about $36). Public
IPv4 addresses on the ALB and NAT gateways add about $22. Usage-driven
charges (LCUs, NAT and endpoint data, logs, egress) grow with traffic.

Some GovCloud rates (interface endpoints, ElastiCache, WAF, CloudWatch,
data transfer) couldn't be verified and use the commercial rate, so treat
the GovCloud figures as a lower bound. AWS WAF switches to $0.01 per protected
resource-hour plus requests on February 1, 2027. Re-check rates in the
[AWS Pricing Calculator](https://calculator.aws/) before you budget.

## Upstream modules

The child modules are built on [terraform-aws-modules](https://github.com/terraform-aws-modules)
from the public Terraform Registry, each pinned to an exact version:

| Module | Version |
|--------|---------|
| terraform-aws-modules/vpc/aws (and `//modules/vpc-endpoints`) | 6.9.0 |
| terraform-aws-modules/alb/aws | 10.5.1 |
| terraform-aws-modules/ecs/aws (`//modules/cluster`, `//modules/service`) | 7.8.0 |
| terraform-aws-modules/elasticache/aws (and `//modules/user-group`) | 1.11.2 |
| terraform-aws-modules/s3-bucket/aws | 5.18.0 |

Checkov's `CKV_TF_1` (git sources pinned to a commit hash) is turned off in
`.checkov.yaml` because exact registry versions are used instead. Commit
`.terraform.lock.hcl` once it's generated so provider checksums are pinned too:

```bash
terraform providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=darwin_amd64
```

## Static analysis

CI runs on every pull request (`.github/workflows/terraform-ci.yml`). To run the
same checks locally:

```bash
pip install pre-commit && pre-commit install
pre-commit run --all-files
```

Checkov suppressions live next to the resource they apply to
(`#checkov:skip=ID:reason`), each with a written reason. Most cover cases where
Checkov can't follow values through module inputs.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_certificate_arn"></a> [certificate_arn](#input\_certificate_arn) | ACM certificate ARN for the HTTPS listener (same region as the ALB). | `string` | n/a | yes |
| <a name="input_container_image"></a> [container_image](#input\_container_image) | Container image to run. Pin it by digest (repo@sha256:...) for immutable, verifiable deployments. | `string` | n/a | yes |
| <a name="input_alarm_email"></a> [alarm_email](#input\_alarm_email) | Optional email address subscribed to the alarm SNS topic. The subscription must be confirmed from the inbox. | `string` | `null` | no |
| <a name="input_alb_deletion_protection"></a> [alb_deletion_protection](#input\_alb_deletion_protection) | Enable deletion protection on the ALB. | `bool` | `true` | no |
| <a name="input_alb_ingress_cidrs"></a> [alb_ingress_cidrs](#input\_alb_ingress_cidrs) | IPv4 CIDRs allowed to reach the ALB on 80/443. Narrow this for internal or partner-only apps. | `list(string)` | `["0.0.0.0/0"]` | no |
| <a name="input_alb_internal"></a> [alb_internal](#input\_alb_internal) | Create an internal (private) ALB instead of an internet-facing one. | `bool` | `false` | no |
| <a name="input_alb_ssl_policy"></a> [alb_ssl_policy](#input\_alb_ssl_policy) | TLS security policy for the HTTPS listener. Default is AWS's recommended FIPS + hybrid post-quantum policy (TLS 1.3/1.2, GCM-only ECDHE ciphers). | `string` | `"ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09"` | no |
| <a name="input_allowed_account_ids"></a> [allowed_account_ids](#input\_allowed_account_ids) | If set, the provider refuses to run against any other AWS account ID. | `list(string)` | `[]` | no |
| <a name="input_autoscaling_max_capacity"></a> [autoscaling_max_capacity](#input\_autoscaling_max_capacity) | Maximum number of tasks the service can scale out to. | `number` | `10` | no |
| <a name="input_availability_zones"></a> [availability_zones](#input\_availability_zones) | Optional explicit AZ names (for example ["us-west-2a", "us-west-2b", "us-west-2c"]). When empty, the first az_count available AZs are used. | `list(string)` | `[]` | no |
| <a name="input_az_count"></a> [az_count](#input\_az_count) | Number of Availability Zones to use (2 or 3). | `number` | `3` | no |
| <a name="input_cache_access_string"></a> [cache_access_string](#input\_cache_access_string) | Valkey ACL access string for the application's IAM-authenticated cache user. | `string` | `"on ~* +@all -@dangerous"` | no |
| <a name="input_cache_engine_version"></a> [cache_engine_version](#input\_cache_engine_version) | Valkey engine version. | `string` | `"8.2"` | no |
| <a name="input_cache_node_type"></a> [cache_node_type](#input\_cache_node_type) | ElastiCache node type. Graviton (g) types give the best price-performance. | `string` | `"cache.t4g.small"` | no |
| <a name="input_cache_num_nodes"></a> [cache_num_nodes](#input\_cache_num_nodes) | Number of cache nodes (1 primary + replicas). At least 2 for Multi-AZ automatic failover. | `number` | `2` | no |
| <a name="input_cache_parameter_group_family"></a> [cache_parameter_group_family](#input\_cache_parameter_group_family) | Parameter group family matching cache_engine_version (valkey8 for 8.x, valkey9 for 9.x). | `string` | `"valkey8"` | no |
| <a name="input_cache_snapshot_retention_days"></a> [cache_snapshot_retention_days](#input\_cache_snapshot_retention_days) | Days to keep automatic cache snapshots (0 disables backups). | `number` | `7` | no |
| <a name="input_compute_mode"></a> [compute_mode](#input\_compute_mode) | Where tasks run: FARGATE (serverless, default) or MANAGED_INSTANCES (ECS Managed Instances: AWS-patched EC2 for workloads that need specific instance types or GPUs). | `string` | `"FARGATE"` | no |
| <a name="input_container_environment"></a> [container_environment](#input\_container_environment) | Plain-text environment variables for the container. Never put secrets here; use container_secrets. | `map(string)` | `{}` | no |
| <a name="input_container_insights"></a> [container_insights](#input\_container_insights) | CloudWatch Container Insights level for the cluster: enhanced, enabled or disabled. | `string` | `"enhanced"` | no |
| <a name="input_container_port"></a> [container_port](#input\_container_port) | Port the container listens on. | `number` | `8080` | no |
| <a name="input_container_readonly_root_filesystem"></a> [container_readonly_root_filesystem](#input\_container_readonly_root_filesystem) | Mount the container root filesystem read-only. Forced to false while enable_execute_command is true. | `bool` | `true` | no |
| <a name="input_container_secrets"></a> [container_secrets](#input\_container_secrets) | Map of environment variable name to Secrets Manager secret ARN or SSM SecureString parameter ARN. The task execution role is granted read access to exactly these ARNs. | `map(string)` | `{}` | no |
| <a name="input_container_user"></a> [container_user](#input\_container_user) | Optional UID[:GID] to run the container as. Set this to a non-root user unless the image already does. | `string` | `null` | no |
| <a name="input_cpu_architecture"></a> [cpu_architecture](#input\_cpu_architecture) | Task CPU architecture: X86_64 or ARM64 (Graviton: better price-performance and lower energy use; the image must support arm64). | `string` | `"X86_64"` | no |
| <a name="input_desired_count"></a> [desired_count](#input\_desired_count) | Initial number of tasks. Keep at least 2 so tasks are spread across AZs. | `number` | `2` | no |
| <a name="input_domain_name"></a> [domain_name](#input\_domain_name) | Optional DNS name (for example app.example.com) for the ALB alias record. | `string` | `null` | no |
| <a name="input_enable_cache"></a> [enable_cache](#input\_enable_cache) | Create an ElastiCache for Valkey replication group for the service. | `bool` | `true` | no |
| <a name="input_enable_execute_command"></a> [enable_execute_command](#input\_enable_execute_command) | Break-glass shell access to running containers through ECS Exec (SSM, KMS-encrypted and logged). Leave off in steady state. Turning it on also makes the root filesystem writable. | `bool` | `false` | no |
| <a name="input_enable_vpc_interface_endpoints"></a> [enable_vpc_interface_endpoints](#input\_enable_vpc_interface_endpoints) | Create interface VPC endpoints (PrivateLink) so tasks reach AWS APIs without the internet. Each endpoint is billed per AZ-hour. | `bool` | `true` | no |
| <a name="input_enable_waf"></a> [enable_waf](#input\_enable_waf) | Attach an AWS WAF web ACL (AWS managed rule groups and a rate limit) to the ALB. | `bool` | `true` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment name (for example dev, stage, prod). | `string` | `"dev"` | no |
| <a name="input_fargate_spot_weight"></a> [fargate_spot_weight](#input\_fargate_spot_weight) | Percentage (0-100) of tasks above the base of 1 placed on Fargate Spot. Spot can cut compute cost by up to 70% but tasks can be interrupted. | `number` | `0` | no |
| <a name="input_health_check_path"></a> [health_check_path](#input\_health_check_path) | HTTP path the target group uses for health checks. | `string` | `"/"` | no |
| <a name="input_iam_permissions_boundary_arn"></a> [iam_permissions_boundary_arn](#input\_iam_permissions_boundary_arn) | Optional IAM permissions boundary applied to every IAM role this stack creates. | `string` | `null` | no |
| <a name="input_log_retention_days"></a> [log_retention_days](#input\_log_retention_days) | Retention, in days, for all CloudWatch log groups this stack creates. | `number` | `365` | no |
| <a name="input_managed_instances_memory_mib"></a> [managed_instances_memory_mib](#input\_managed_instances_memory_mib) | Memory range, in MiB, for ECS Managed Instances (used only when compute_mode is MANAGED_INSTANCES). | `object({min = number, max = number})` | `{"min": 1024, "max": 8192}` | no |
| <a name="input_managed_instances_vcpu"></a> [managed_instances_vcpu](#input\_managed_instances_vcpu) | vCPU range for ECS Managed Instances (used only when compute_mode is MANAGED_INSTANCES). | `object({min = number, max = number})` | `{"min": 1, "max": 4}` | no |
| <a name="input_project"></a> [project](#input\_project) | Project name. Used as the prefix for every resource name. | `string` | `"objecttechnica"` | no |
| <a name="input_region"></a> [region](#input\_region) | AWS region to deploy into. Commercial (for example us-west-2) and GovCloud (us-gov-west-1, us-gov-east-1) are both supported. | `string` | `"us-west-2"` | no |
| <a name="input_route53_zone_id"></a> [route53_zone_id](#input\_route53_zone_id) | Optional Route 53 hosted zone ID. When set together with domain_name, an alias A record is created for the ALB. | `string` | `null` | no |
| <a name="input_single_nat_gateway"></a> [single_nat_gateway](#input\_single_nat_gateway) | Use one shared NAT gateway instead of one per AZ. Saves money but makes the AZ that hosts it a single point of failure for egress. Fine for dev, not for prod. | `bool` | `false` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags merged into the provider default_tags (for example Owner, CostCenter, DataClassification). | `map(string)` | `{}` | no |
| <a name="input_task_cpu"></a> [task_cpu](#input\_task_cpu) | Task-level CPU units (1 vCPU = 1024). | `number` | `512` | no |
| <a name="input_task_memory"></a> [task_memory](#input\_task_memory) | Task-level memory in MiB. | `number` | `1024` | no |
| <a name="input_use_fips_endpoint"></a> [use_fips_endpoint](#input\_use_fips_endpoint) | Use FIPS 140-validated AWS API endpoints. | `bool` | `true` | no |
| <a name="input_vpc_cidr"></a> [vpc_cidr](#input\_vpc_cidr) | IPv4 CIDR block for the VPC. Must be /16 for the default subnet layout. | `string` | `"10.10.0.0/16"` | no |
| <a name="input_vpc_interface_endpoints"></a> [vpc_interface_endpoints](#input\_vpc_interface_endpoints) | Interface endpoint services to create when enable_vpc_interface_endpoints is true. | `list(string)` | `["ecr.api", "ecr.dkr", "logs", "kms", "ssm", "ssmmessages", "secretsmanager", "sts"]` | no |
| <a name="input_waf_rate_limit"></a> [waf_rate_limit](#input\_waf_rate_limit) | Maximum requests per 5-minute window allowed from a single IP before WAF blocks it. | `number` | `2000` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alarm_topic_arn"></a> [alarm_topic_arn](#output\_alarm_topic_arn) | SNS topic that receives CloudWatch alarm notifications. |
| <a name="output_alb_dns_name"></a> [alb_dns_name](#output\_alb_dns_name) | ALB DNS name. |
| <a name="output_alb_logs_bucket"></a> [alb_logs_bucket](#output\_alb_logs_bucket) | S3 bucket that receives ALB access and connection logs. |
| <a name="output_alb_zone_id"></a> [alb_zone_id](#output\_alb_zone_id) | ALB hosted zone ID (for alias records managed elsewhere). |
| <a name="output_app_url"></a> [app_url](#output\_app_url) | HTTPS URL of the application. |
| <a name="output_cache_primary_endpoint"></a> [cache_primary_endpoint](#output\_cache_primary_endpoint) | Valkey primary endpoint (TLS on port 6379). Null when enable_cache is false. |
| <a name="output_cache_reader_endpoint"></a> [cache_reader_endpoint](#output\_cache_reader_endpoint) | Valkey reader endpoint. Null when enable_cache is false. |
| <a name="output_cache_username"></a> [cache_username](#output\_cache_username) | IAM-authenticated Valkey user name for the application. |
| <a name="output_ecs_cluster_name"></a> [ecs_cluster_name](#output\_ecs_cluster_name) | ECS cluster name. |
| <a name="output_ecs_exec_command"></a> [ecs_exec_command](#output\_ecs_exec_command) | Example ECS Exec command (only works while enable_execute_command is true). |
| <a name="output_ecs_service_name"></a> [ecs_service_name](#output\_ecs_service_name) | ECS service name. |
| <a name="output_kms_data_key_arn"></a> [kms_data_key_arn](#output\_kms_data_key_arn) | CMK used for application data at rest. |
| <a name="output_kms_logs_key_arn"></a> [kms_logs_key_arn](#output\_kms_logs_key_arn) | CMK used for logs, ECS Exec and alarms. |
| <a name="output_nat_public_ips"></a> [nat_public_ips](#output\_nat_public_ips) | NAT gateway Elastic IPs (allowlist these for outbound calls to partner APIs). |
| <a name="output_private_subnet_ids"></a> [private_subnet_ids](#output\_private_subnet_ids) | Private subnet IDs (ECS tasks). |
| <a name="output_task_role_arn"></a> [task_role_arn](#output\_task_role_arn) | IAM role the application containers run as. |
| <a name="output_vpc_id"></a> [vpc_id](#output\_vpc_id) | VPC ID. |
<!-- END_TF_DOCS -->

## License

MIT. See [LICENSE](LICENSE).
