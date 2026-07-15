terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  # LOCAL state for now: terraform.tfstate is written into THIS folder.
  # To go remote later, replace this with the S3 backend (see README /
  # bootstrap) and run: terraform init -migrate-state
  backend "local" {}
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Environment = "production"
      ManagedBy   = "terraform"
      Project     = "eks-flat"
    }
  }
}
