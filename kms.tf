################################################################################
# Customer-managed KMS keys (FIPS 140-3 Level 3 HSMs)
#
# Two keys, split by data classification:
#   logs - CloudWatch Logs (app, VPC flow, WAF, ECS Exec, ElastiCache logs),
#          the ECS Exec session channel, and the alarm SNS topic
#   data - application data at rest (ElastiCache)
################################################################################

data "aws_iam_policy_document" "kms_logs" {
  #checkov:skip=CKV_AWS_109:Key policy. Resource "*" means this key only; access is delegated to IAM in the account.
  #checkov:skip=CKV_AWS_111:Key policy. Resource "*" means this key only; service principals are scoped by condition.
  #checkov:skip=CKV_AWS_356:Key policy. Resource "*" means this key only.
  statement {
    sid       = "AccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }

  statement {
    sid = "CloudWatchLogs"
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*",
    ]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["logs.${local.region}.${local.dns_suffix}"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:*"]
    }
  }

  statement {
    sid       = "CloudWatchAlarmsToSNS"
    actions   = ["kms:Decrypt", "kms:GenerateDataKey*"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.${local.dns_suffix}"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_kms_key" "logs" {
  description             = "${local.name} logs, ECS Exec sessions and alarm notifications"
  enable_key_rotation     = true
  rotation_period_in_days = 365
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms_logs.json
}

resource "aws_kms_alias" "logs" {
  name          = "alias/${local.name}-logs"
  target_key_id = aws_kms_key.logs.key_id
}

data "aws_iam_policy_document" "kms_data" {
  #checkov:skip=CKV_AWS_109:Key policy. Resource "*" means this key only; access is delegated to IAM in the account.
  #checkov:skip=CKV_AWS_111:Key policy. Resource "*" means this key only; service principals are scoped by condition.
  #checkov:skip=CKV_AWS_356:Key policy. Resource "*" means this key only.
  statement {
    sid       = "AccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }
}

# Key users are granted through IAM (account-root delegation). ElastiCache
# creates its own grants with the deploying principal's credentials.
resource "aws_kms_key" "data" {
  description             = "${local.name} application data at rest"
  enable_key_rotation     = true
  rotation_period_in_days = 365
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms_data.json
}

resource "aws_kms_alias" "data" {
  name          = "alias/${local.name}-data"
  target_key_id = aws_kms_key.data.key_id
}
