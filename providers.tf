provider "aws" {
  region = var.region

  # FIPS 140-validated endpoints for every service that offers one.
  use_fips_endpoint = var.use_fips_endpoint

  # Application Auto Scaling has no "-fips" hostname. In GovCloud the standard
  # regional endpoint is itself FIPS-validated; in commercial regions there is
  # no FIPS option. Pin it explicitly so use_fips_endpoint doesn't resolve to a
  # hostname that doesn't exist. https://aws.amazon.com/compliance/fips/
  endpoints {
    applicationautoscaling = "https://application-autoscaling.${var.region}.amazonaws.com"
  }

  # Guard rail: refuse to run against an unexpected account.
  allowed_account_ids = length(var.allowed_account_ids) > 0 ? var.allowed_account_ids : null

  default_tags {
    tags = local.default_tags
  }
}
