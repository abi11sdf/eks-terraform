# ============================================================
# PRODUCTION environment (modular)
# Thin wrapper: all values come from terraform.tfvars.
# ============================================================

provider "aws" {
  region = var.region
}

module "eks_cluster" {
  source = "../../modules/eks-cluster"

  environment  = var.environment
  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr

  single_nat_gateway = var.single_nat_gateway

  instance_types = var.instance_types
  min_size       = var.min_size
  desired_size   = var.desired_size
  max_size       = var.max_size
  disk_size      = var.disk_size

  endpoint_public_access       = var.endpoint_public_access
  endpoint_public_access_cidrs = var.endpoint_public_access_cidrs
}
