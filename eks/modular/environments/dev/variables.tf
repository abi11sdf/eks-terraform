# ============================================================
# Environment inputs. Values live in terraform.tfvars.
# These mirror the eks-cluster module's inputs so main.tf can
# stay a thin, value-free module call.
# ============================================================

variable "region" {
  description = "AWS region for this environment."
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev | qa | production)."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR (/16 or larger)."
  type        = string
}

variable "single_nat_gateway" {
  description = "true = one shared NAT (cheap). false = one NAT per AZ (HA)."
  type        = bool
}

variable "instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
}

variable "min_size" {
  description = "Minimum node count."
  type        = number
}

variable "desired_size" {
  description = "Desired node count."
  type        = number
}

variable "max_size" {
  description = "Maximum node count."
  type        = number
}

variable "disk_size" {
  description = "Root EBS volume size per node (GB)."
  type        = number
}

variable "endpoint_public_access" {
  description = "Expose the Kubernetes API publicly (gated by CIDRs)."
  type        = bool
}

variable "endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint (443)."
  type        = list(string)
}
