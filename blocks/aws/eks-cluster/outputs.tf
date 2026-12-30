output "cluster_name" {
  description = "Cluster name."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "Cluster ARN."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "Endpoint of the Kubernetes API (private)."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority" {
  description = "Base64 certificate authority of the cluster."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  description = "Id of the security group that EKS creates for the cluster."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "cluster_role_arn" {
  description = "ARN of the cluster role."
  value       = aws_iam_role.this.arn
}

output "cluster_role_name" {
  description = "Name of the cluster role."
  value       = aws_iam_role.this.name
}

output "kubernetes_version" {
  description = "Kubernetes version of the control plane."
  value       = aws_eks_cluster.this.version
}

output "log_group_name" {
  description = "Name of the control plane log group."
  value       = aws_cloudwatch_log_group.this.name
}

output "effective_settings" {
  description = "Settings the cluster was configured with (read by the unit tests of the components)."
  value = {
    cluster_name            = aws_eks_cluster.this.name
    kubernetes_version      = aws_eks_cluster.this.version
    endpoint_private_access = aws_eks_cluster.this.vpc_config[0].endpoint_private_access
    endpoint_public_access  = aws_eks_cluster.this.vpc_config[0].endpoint_public_access
    authentication_mode     = aws_eks_cluster.this.access_config[0].authentication_mode
    creator_admin           = aws_eks_cluster.this.access_config[0].bootstrap_cluster_creator_admin_permissions
    log_types               = aws_eks_cluster.this.enabled_cluster_log_types
    deletion_protection     = aws_eks_cluster.this.deletion_protection
    support_type            = aws_eks_cluster.this.upgrade_policy[0].support_type
    secrets_kms_key_arn     = var.secrets_kms_key_arn
    log_retention_days      = aws_cloudwatch_log_group.this.retention_in_days
    log_group_kms_key_arn   = aws_cloudwatch_log_group.this.kms_key_id
    role_name               = aws_iam_role.this.name
    role_boundary           = aws_iam_role.this.permissions_boundary
    policy_document         = jsondecode(aws_iam_role_policy.secrets.policy)
  }
}
