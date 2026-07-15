# ============================================================
# CLUSTER API SECURITY GROUP (hand-written)
# Locks the control-plane endpoint down: the ONLY inbound rule
# is HTTPS/443 from the allowed CIDRs. Everything else is closed.
# EKS still creates its own managed SG for node<->control-plane
# traffic, so intra-cluster communication keeps working.
# ============================================================

resource "aws_security_group" "cluster" {
  name        = "${var.cluster_name}-cluster-sg"
  description = "EKS API endpoint - 443 only, from allowed CIDRs"
  vpc_id      = aws_vpc.this.id
  tags        = { Name = "${var.cluster_name}-cluster-sg" }
}

# Inbound: HTTPS (443) only, restricted to allowed CIDRs.
resource "aws_vpc_security_group_ingress_rule" "cluster_https" {
  count             = length(var.allowed_cidrs)
  security_group_id = aws_security_group.cluster.id
  description       = "Kubernetes API"
  cidr_ipv4         = var.allowed_cidrs[count.index]
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# Outbound: allow all (control plane must reach nodes, AWS APIs, etc.).
resource "aws_vpc_security_group_egress_rule" "cluster_all" {
  security_group_id = aws_security_group.cluster.id
  description       = "Allow all egress"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
