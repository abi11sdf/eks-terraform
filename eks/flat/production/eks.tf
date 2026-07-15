# ============================================================
# EKS CLUSTER + MANAGED NODE GROUP (hand-written)
# ============================================================

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.cluster_version
  role_arn = aws_iam_role.cluster.arn

  vpc_config {
    # Control plane spans private + public subnets.
    subnet_ids              = concat(aws_subnet.private[*].id, aws_subnet.public[*].id)
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    # Public endpoint (443) is reachable ONLY from these CIDRs.
    public_access_cidrs = var.allowed_cidrs
    # Extra SG that closes everything except 443 from allowed CIDRs.
    security_group_ids = [aws_security_group.cluster.id]
  }

  # RBAC-based authentication. API mode + aws-auth ConfigMap, and the
  # identity running Terraform gets cluster-admin so kubectl works.
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  # Envelope-encrypt Kubernetes Secrets with a dedicated KMS key (see kms.tf).
  encryption_config {
    provider {
      key_arn = aws_kms_key.eks.arn
    }
    resources = ["secrets"]
  }

  # Full control-plane logging to CloudWatch.
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  depends_on = [
    aws_iam_role_policy_attachment.cluster_policy,
    aws_iam_role_policy.cluster_kms,
  ]
}

resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.cluster_name}-ng"
  node_role_arn   = aws_iam_role.node.arn

  # Nodes go in PRIVATE subnets (egress via NAT, not reachable inbound).
  subnet_ids     = aws_subnet.private[*].id
  instance_types = var.node_instance_types
  capacity_type  = "ON_DEMAND"

  # Launch template enforces IMDSv2 + encrypted gp3 root volume (see
  # launch-template.tf). Disk size therefore lives in the template, not here.
  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  # Roll nodes gradually instead of all at once.
  update_config {
    max_unavailable_percentage = 33
  }

  depends_on = [
    aws_iam_role_policy_attachment.node_worker,
    aws_iam_role_policy_attachment.node_cni,
    aws_iam_role_policy_attachment.node_ecr,
  ]
}
