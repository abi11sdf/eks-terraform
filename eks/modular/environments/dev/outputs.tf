output "cluster_name" {
  value = module.eks_cluster.cluster_name
}

output "cluster_endpoint" {
  value = module.eks_cluster.cluster_endpoint
}

output "vpc_id" {
  value = module.eks_cluster.vpc_id
}

# Run this after apply to point kubectl at the cluster.
output "configure_kubectl" {
  value = "aws eks update-kubeconfig --region us-east-1 --name ${module.eks_cluster.cluster_name}"
}
