################################################################################
# S3 bucket for ALB access and connection logs
#
# ALB log delivery supports only SSE-S3 (AES256), not SSE-KMS:
# https://docs.aws.amazon.com/elasticloadbalancing/latest/application/enable-access-logging.html
################################################################################

data "aws_caller_identity" "current" {}

module "alb_logs_bucket" {
  #checkov:skip=CKV_AWS_145:ALB log delivery supports only SSE-S3 (AES256), not SSE-KMS.
  #checkov:skip=CKV_AWS_144:Cross-region replication isn't required for operational ALB logs (cost); versioning protects against deletion.
  #checkov:skip=CKV2_AWS_62:No consumer for bucket event notifications.
  #checkov:skip=CKV_AWS_19:SSE-S3 is configured through server_side_encryption_configuration.
  #checkov:skip=CKV_AWS_21:Versioning is enabled through the versioning input.
  #checkov:skip=CKV_AWS_300:abort_incomplete_multipart_upload_days = 7 is set in lifecycle_rule.
  #checkov:skip=CKV2_AWS_5:The module's optional file-system security group is not created.
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "5.18.0"

  bucket        = "${var.name}-alb-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = false

  # Block Public Access and bucket-owner-enforced ownership (ACLs disabled).
  block_public_acls        = true
  block_public_policy      = true
  ignore_public_acls       = true
  restrict_public_buckets  = true
  control_object_ownership = true
  object_ownership         = "BucketOwnerEnforced"

  versioning = {
    enabled = true
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }

  # Partition- and region-aware ELB log delivery principals, TLS-only access.
  attach_elb_log_delivery_policy        = true
  attach_lb_log_delivery_policy         = true
  attach_deny_insecure_transport_policy = true
  attach_require_latest_tls_policy      = true

  lifecycle_rule = [
    {
      id      = "retention"
      enabled = true

      abort_incomplete_multipart_upload_days = 7

      transition = [
        {
          days          = 30
          storage_class = "STANDARD_IA"
        },
      ]

      expiration = {
        days = var.log_retention_days
      }

      noncurrent_version_expiration = {
        noncurrent_days = 30
      }
    },
  ]
}
