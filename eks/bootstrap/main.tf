# ============================================================
# BACKEND BOOTSTRAP  (run this ONCE, before anything else)
# Creates the S3 bucket + DynamoDB table that every environment's
# remote state (versions.tf `backend "s3"`) depends on.
#
# Chicken-and-egg: this config uses LOCAL state (there is no bucket
# yet). Commit the resulting terraform.tfstate, or import later.
#
#   cd eks/bootstrap && terraform init && terraform apply
# ============================================================

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project   = "eks"
      ManagedBy = "terraform"
      Component = "tf-backend"
    }
  }
}

# ---- State bucket: versioned + encrypted + fully private ----
resource "aws_s3_bucket" "state" {
  bucket = var.state_bucket_name

  # Guard rail: never let `terraform destroy` nuke the state bucket.
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ---- Lock table (prevents concurrent applies clobbering state) ----
resource "aws_dynamodb_table" "locks" {
  name         = var.lock_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}
