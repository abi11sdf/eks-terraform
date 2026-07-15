terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  # Remote state in S3 (bucket + lock table created by eks/bootstrap).
  # Each environment gets its own key so state never collides.
  backend "s3" {
    bucket         = "vhai-terraform-state"
    key            = "eks/modular/production/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "vhai-terraform-locks"
    encrypt        = true
  }
}
