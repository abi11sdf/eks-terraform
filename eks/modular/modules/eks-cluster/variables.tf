# ============================================================
# Inputs for the reusable EKS-cluster module.
# Every environment (dev / qa / production) sets these to its
# own tier. No defaults for env-specific values on purpose, so a
# caller can't accidentally ship the wrong size.
# ============================================================

variable "environment" {
  description = "Environment name (dev | qa | production). Used in tags/names."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "production"], var.environment)
    error_message = "environment must be one of: dev, qa, production."
  }
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,99}$", var.cluster_name))
    error_message = "cluster_name must be lowercase alphanumeric/hyphen and start with a letter."
  }
}

variable "cluster_version" {
  description = "Kubernetes version."
  type        = string
  default     = "1.30"
}

variable "vpc_cidr" {
  description = "VPC CIDR. /16 expected; subnets are carved from it."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && tonumber(split("/", var.vpc_cidr)[1]) <= 16
    error_message = "vpc_cidr must be a valid CIDR of /16 or larger (e.g. 10.0.0.0/16)."
  }
}

variable "single_nat_gateway" {
  description = "true = one shared NAT (cheap, dev/qa). false = one NAT per AZ (HA, prod)."
  type        = bool
  default     = false
}

# ---- Node group sizing ----
variable "instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
  default     = ["t3.large"]
}

variable "min_size" {
  type = number

  validation {
    condition     = var.min_size >= 1
    error_message = "min_size must be at least 1."
  }
}

variable "desired_size" {
  type = number

  # Cross-variable validation (Terraform >= 1.9).
  validation {
    condition     = var.desired_size >= var.min_size && var.desired_size <= var.max_size
    error_message = "desired_size must be between min_size and max_size (inclusive)."
  }
}

variable "max_size" {
  type = number

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "max_size must be >= min_size."
  }
}

variable "disk_size" {
  description = "Root EBS volume size per node (GB)."
  type        = number
  default     = 100

  validation {
    condition     = var.disk_size >= 20
    error_message = "disk_size must be at least 20 GB."
  }
}

# ---- API endpoint exposure ----
variable "endpoint_public_access" {
  description = "Expose the Kubernetes API publicly (still gated by CIDRs below)."
  type        = bool
  default     = true
}

variable "endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint (443). Everything else closed."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
