# Well-Architected and security control mapping

This maps what the stack does to the six pillars of the
[AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
and to the NIST SP 800-53 Rev. 5 controls it helps satisfy. It's a design
reference, not an assessment: a control is met only when the whole system
(people, process and the application) meets it.

## Security

| Area | What the stack does | NIST 800-53 |
|------|--------------------|-------------|
| Identity and access | One IAM role per purpose (task execution, task, flow logs, Managed Instances); task execution role reads only the secret ARNs you list; optional permissions boundary on every role; `allowed_account_ids` guard on the provider | AC-2, AC-3, AC-6 |
| No standing access | No bastion, no SSH, no key pairs. ECS Exec is off by default and audited when on | AC-17, AC-6(9), AU-12 |
| Network protection | Tasks and cache in private subnets with no public IPs; security groups reference each other instead of CIDRs; ALB egress limited to the container port; default security group has no rules; interface endpoints keep AWS API traffic off the internet | SC-7, SC-7(5), AC-4 |
| Edge protection | AWS WAF with Amazon IP reputation, common rule set, known bad inputs (Log4j) and a per-IP rate limit; ALB drops invalid headers and mitigates request desync | SC-5, SI-3, SI-4 |
| Encryption in transit | HTTPS only (HTTP redirects); `ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09` (TLS 1.3/1.2, FIPS, hybrid post-quantum key exchange); Valkey with `transit_encryption_mode = required`; FIPS API endpoints; TLS-only S3 and SNS policies | SC-8, SC-8(1), SC-13 |
| Encryption at rest | Customer-managed KMS keys with rotation for all log groups, ECS Exec, SNS and ElastiCache; SSE-S3 for ALB logs (the only option ALB supports) | SC-12, SC-13, SC-28 |
| Secrets | Injected at runtime from Secrets Manager / SSM; cache uses IAM auth with short-lived tokens, so there are no stored passwords | IA-5, IA-5(7), SC-28 |
| Compute hardening | Read-only root filesystem, all Linux capabilities dropped, init process, AWS-managed runtime (Fargate or Managed Instances, which are FIPS-mode by default in GovCloud) | CM-6, CM-7, SI-2 |
| Detection and logging | VPC flow logs (all traffic), ALB access and connection logs, WAF logs with `authorization` and `cookie` redacted, container logs, ECS Exec transcripts, ElastiCache slow and engine logs, all retained 365 days by default | AU-2, AU-3, AU-9, AU-11, AU-12 |
| Supply chain | Images referenced by digest; registry modules pinned to exact versions; CI actions pinned to commit SHAs; Checkov, Trivy, tflint and Gitleaks on every pull request | SA-11, SR-3, CM-14 |

## Reliability

- Spread across 2-3 Availability Zones: subnets, a NAT gateway per AZ, ALB, tasks (with AZ rebalancing) and cache nodes.
- ECS deployment circuit breaker rolls back failed deployments automatically; 100%/200% min/max keeps capacity during deploys.
- Target-tracking autoscaling on CPU and memory, with the minimum set to `desired_count`.
- ALB health checks with fast deregistration (30 s).
- ElastiCache Multi-AZ with automatic failover and daily snapshots (`cache_snapshot_retention_days`).
- Protection against accidental deletion: ALB deletion protection, KMS 30-day deletion window, versioned log bucket.

## Operational excellence

- Everything is code, in one root module, with typed and validated inputs.
- Partial S3 backend with native locking and encryption; no account details in source.
- Container Insights (enhanced) for task- and container-level metrics.
- Alarms to a single SNS topic: ALB 5xx, target 5xx, unhealthy targets, p99 latency, ECS CPU, cache CPU and memory.
- CI gates: format, validate, lint and security scans before merge.

## Performance efficiency

- Fargate sizing by task (`task_cpu`, `task_memory`); Managed Instances pick current-generation instances that fit the requested vCPU and memory ranges.
- Graviton option (`cpu_architecture = "ARM64"`); Graviton cache nodes by default.
- HTTP/2 on the ALB; cross-zone load balancing.

## Cost optimization

- Fargate Spot mix (`fargate_spot_weight`), single NAT gateway and optional interface endpoints for non-production.
- Free S3 gateway endpoint carries ECR image layers, which reduces NAT data-processing charges.
- Log bucket lifecycle: Standard-IA after 30 days, expiry at `log_retention_days`.
- Consistent tagging (`Project`, `Environment`, `ManagedBy`, plus `tags`) propagated to tasks for cost allocation.

## Sustainability

- Fargate and Managed Instances bin-pack and right-size, so there's no idle fleet.
- Graviton options use less energy for the same work.
- Autoscaling scales in when demand drops; Spot uses spare capacity.

## Known gaps and decisions for the adopting team

| Item | Why it isn't in the code | Suggested action |
|------|--------------------------|------------------|
| TLS from ALB to container | Needs the app to serve TLS | Serve HTTPS in the container and switch the target group to HTTPS if your boundary requires SC-8 end to end |
| AWS Config, GuardDuty, Security Hub, CloudTrail | Account-level services, normally managed centrally in a multi-account organization | Make sure the account is enrolled in your org-wide baseline |
| Interface endpoint policies | Default (full access) policies are used | Add endpoint policies that restrict access to your account or org |
| Container image scanning and signing | Lives in the image build pipeline | Enable ECR enhanced scanning and image signing; deploy by digest |
| Backups to a separate account | Snapshots stay in the same account | Copy cache snapshots to a backup account with AWS Backup if required |
