# ============================================================
# REUSABLE EKS-CLUSTER MODULE
# Wraps the community VPC + EKS modules so every environment
# (dev / qa / production) is one short, consistent module call.
#   https://github.com/terraform-aws-modules/terraform-aws-vpc
#   https://github.com/terraform-aws-modules/terraform-aws-eks
# ============================================================

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 3)

  # Carve 3 private + 3 public /24s out of the VPC /16.
  # private => x.x.1/2/3.0/24 ; public => x.x.101/102/103.0/24
  private_subnets = [for i in range(3) : cidrsubnet(var.vpc_cidr, 8, i + 1)]
  public_subnets  = [for i in range(3) : cidrsubnet(var.vpc_cidr, 8, i + 101)]

  tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "eks-modular"
  }
}

# ---- Networking ----
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.8"

  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  private_subnets = local.private_subnets
  public_subnets  = local.public_subnets

  # NAT gives PRIVATE subnets egress-only internet (no inbound).
  enable_nat_gateway = true
  single_nat_gateway = var.single_nat_gateway

  # VPC Flow Logs -> CloudWatch (network audit trail; best practice).
  enable_flow_log                      = true
  create_flow_log_cloudwatch_iam_role  = true
  create_flow_log_cloudwatch_log_group = true
  flow_log_max_aggregation_interval    = 60

  # Tags EKS needs to discover subnets for load balancers.
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = local.tags
}

# ---- EKS cluster + managed node group ----
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.8"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Public endpoint (443) restricted to allowed CIDRs, plus private access.
  cluster_endpoint_public_access       = var.endpoint_public_access
  cluster_endpoint_public_access_cidrs = var.endpoint_public_access_cidrs
  cluster_endpoint_private_access      = true

  # RBAC-based authentication; the identity running Terraform gets admin.
  authentication_mode                      = "API_AND_CONFIG_MAP"
  enable_cluster_creator_admin_permissions = true

  # IRSA / OIDC provider (needed by the AWS Load Balancer Controller etc.).
  enable_irsa = true

  # Full control-plane logging -> CloudWatch.
  cluster_enabled_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  # Envelope-encrypt Kubernetes Secrets with a dedicated, rotated KMS key
  # (the module creates and grants the key when create_kms_key = true).
  create_kms_key            = true
  enable_kms_key_rotation   = true
  cluster_encryption_config = { resources = ["secrets"] }

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets # nodes in private subnets

  cluster_addons = {
    coredns    = {}
    kube-proxy = {}
    vpc-cni    = {}
  }

  eks_managed_node_groups = {
    default = {
      instance_types = var.instance_types
      capacity_type  = "ON_DEMAND"

      min_size     = var.min_size
      max_size     = var.max_size
      desired_size = var.desired_size

      # Roll nodes gradually on updates instead of all at once.
      update_config = {
        max_unavailable_percentage = 33
      }

      # CloudWatch detailed (1-min) monitoring.
      enable_monitoring = true

      # Enforce IMDSv2 and stop containers from reaching node credentials
      # via the metadata endpoint (hop limit 1). Pods should use IRSA.
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }

      # Root volume. Set via block_device_mappings because this module
      # builds a custom launch template, where top-level disk_size is ignored.
      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = var.disk_size
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }
    }
  }

  tags = local.tags
}
