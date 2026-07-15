# Module only declares provider REQUIREMENTS — no provider config,
# no backend. Those live in each environment that consumes this module.
terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }
}
