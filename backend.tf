# Partial backend configuration. Supply the rest at init time so no account
# details live in source control:
#
#   terraform init -backend-config=backend.hcl
#
# See backend.hcl.example for the expected keys.
terraform {
  backend "s3" {
    encrypt      = true
    use_lockfile = true
  }
}
