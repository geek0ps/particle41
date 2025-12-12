# Data sources for Terraform configuration

# Get available availability zones in the current region
data "aws_availability_zones" "available" {
  state = "available"
}

# Get current AWS caller identity (useful for IAM policies and outputs)
data "aws_caller_identity" "current" {}

# Get current AWS region (useful for dynamic region references)
data "aws_region" "current" {}

