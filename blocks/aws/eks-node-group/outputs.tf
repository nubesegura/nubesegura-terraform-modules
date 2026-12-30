output "node_group_name" {
  description = "Node group name."
  value       = aws_eks_node_group.this.node_group_name
}

output "node_group_arn" {
  description = "Node group ARN."
  value       = aws_eks_node_group.this.arn
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling group that EKS creates."
  value       = aws_eks_node_group.this.resources[0].autoscaling_groups[0].name
}

output "node_role_arn" {
  description = "ARN of the node role."
  value       = aws_iam_role.this.arn
}

output "node_role_name" {
  description = "Name of the node role."
  value       = aws_iam_role.this.name
}

output "launch_template_id" {
  description = "Id of the launch template."
  value       = aws_launch_template.this.id
}

output "effective_settings" {
  description = "Settings the node group was configured with (read by the unit tests of the components)."
  value = {
    node_group_name    = aws_eks_node_group.this.node_group_name
    cluster_name       = aws_eks_node_group.this.cluster_name
    kubernetes_version = var.kubernetes_version
    ami_type           = aws_eks_node_group.this.ami_type
    capacity_type      = aws_eks_node_group.this.capacity_type
    instance_types     = aws_eks_node_group.this.instance_types
    scaling            = var.scaling
    volume_size_gb     = var.volume_size_gb
    volume_kms_key_arn = var.volume_kms_key_arn
    metadata_tokens    = aws_launch_template.this.metadata_options[0].http_tokens
    metadata_hop_limit = aws_launch_template.this.metadata_options[0].http_put_response_hop_limit
    security_group_ids = aws_launch_template.this.vpc_security_group_ids
    taints             = var.taints
    role_name          = aws_iam_role.this.name
    role_boundary      = aws_iam_role.this.permissions_boundary
  }
}
