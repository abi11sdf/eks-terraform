terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  # LOCAL state on purpose: this config CREATES the remote backend that
  # everything else uses, so it can't store its own state there yet.
}
