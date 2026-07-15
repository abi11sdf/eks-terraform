# ============================================================
# KMS KEY for Kubernetes Secrets envelope encryption (hand-written)
# The EKS control-plane role must be allowed to use this key, so we
# attach an inline policy granting exactly the needed KMS actions.
# ============================================================

resource "aws_kms_key" "eks" {
  description             = "EKS secrets envelope encryption - ${var.cluster_name}"
  enable_key_rotation     = true
  deletion_window_in_days = 7
  tags                    = { Name = "${var.cluster_name}-eks-kms" }
}

resource "aws_kms_alias" "eks" {
  name          = "alias/${var.cluster_name}-eks"
  target_key_id = aws_kms_key.eks.key_id
}

# Let the cluster control-plane role use the key for envelope encryption.
resource "aws_iam_role_policy" "cluster_kms" {
  name = "${var.cluster_name}-cluster-kms"
  role = aws_iam_role.cluster.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:DescribeKey",
        "kms:CreateGrant",
        "kms:ListGrants",
      ]
      Resource = aws_kms_key.eks.arn
    }]
  })
}
