output "role_arn" {
  description = "Role ARN."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Role name."
  value       = aws_iam_role.this.name
}

output "association_id" {
  description = "Id of the pod identity association."
  value       = aws_eks_pod_identity_association.this.association_id
}

output "association_arn" {
  description = "ARN of the pod identity association."
  value       = aws_eks_pod_identity_association.this.association_arn
}

output "effective_settings" {
  description = "Settings the role and the association were configured with (read by the unit tests of the components)."
  value = {
    cluster_name         = aws_eks_pod_identity_association.this.cluster_name
    namespace            = aws_eks_pod_identity_association.this.namespace
    service_account      = aws_eks_pod_identity_association.this.service_account
    role_name            = aws_iam_role.this.name
    role_description     = aws_iam_role.this.description
    role_session_seconds = aws_iam_role.this.max_session_duration
    role_boundary        = aws_iam_role.this.permissions_boundary
    boundary_policy_arn  = local.boundary_policy_arn
    role_inline_policies = 1
    policy_name          = aws_iam_role_policy.this.name
    trust_document       = jsondecode(aws_iam_role.this.assume_role_policy)
    policy_document      = jsondecode(aws_iam_role_policy.this.policy)
  }
}
