# ============================================================
# QA tier — mid-size.
# ============================================================

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "cluster_name" {
  type    = string
  default = "vhai-qa"
}

variable "cluster_version" {
  type    = string
  default = "1.30"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "azs" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.1.0/24", "10.20.2.0/24", "10.20.3.0/24"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.101.0/24", "10.20.102.0/24", "10.20.103.0/24"]
}

# Still cheap: one shared NAT.
variable "single_nat_gateway" {
  type    = bool
  default = true
}

variable "endpoint_public_access" {
  type    = bool
  default = true
}

# Restricted: REPLACE placeholder with your office / VPN egress IPs.
variable "allowed_cidrs" {
  type    = list(string)
  default = ["203.0.113.0/24"]
}

# ---- Node group (qa tier) ----
variable "node_instance_types" {
  type    = list(string)
  default = ["t3.large"]
}

variable "node_disk_size" {
  type    = number
  default = 80
}

variable "node_desired_size" {
  type    = number
  default = 3
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 5
}
