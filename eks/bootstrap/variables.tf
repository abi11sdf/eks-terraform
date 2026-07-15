variable "region" {
  type    = string
  default = "us-east-1"
}

# Must match the `bucket` in every environment's versions.tf backend block.
variable "state_bucket_name" {
  type    = string
  default = "vhai-terraform-state"
}

# Must match the `dynamodb_table` in every environment's backend block.
variable "lock_table_name" {
  type    = string
  default = "vhai-terraform-locks"
}
