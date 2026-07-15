# ============================================================
# NODE LAUNCH TEMPLATE (hand-written)
# We deliberately DO NOT set image_id or user_data: the EKS managed
# node group injects the correct EKS-optimized AMI and bootstrap for
# us. We only override the security-relevant bits:
#   - IMDSv2 required, hop limit 1 (containers can't steal node creds)
#   - encrypted gp3 root volume
#   - detailed CloudWatch monitoring
# ============================================================

resource "aws_launch_template" "node" {
  name_prefix = "${var.cluster_name}-node-"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  monitoring {
    enabled = true
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = var.node_disk_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${var.cluster_name}-node" }
  }

  lifecycle {
    create_before_destroy = true
  }
}
