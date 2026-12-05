data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# The result is sorted and sliced to az_count in locals, so a newly added AZ
# can't change which zones are used. Set var.availability_zones to pin them
# explicitly.
data "aws_availability_zones" "available" {
  #checkov:skip=CKV_AWS_394:Sorted and sliced to az_count (or overridden by var.availability_zones), so new AZs never change placement.
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}
