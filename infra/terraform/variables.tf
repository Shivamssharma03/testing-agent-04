# Values below with no default are supplied at pipeline runtime via TF_VAR_*
# environment variables, exported from GitHub Actions repository variables
# (see .github/workflows/infra-plan.yml / infra-apply.yml). Do not hardcode
# literal defaults for these -- the repo variables are the source of truth.

variable "aws_region" {
  description = "AWS region for all resources (from repo variable AWS_REGION)"
  type        = string
}

variable "subnet_public_count" {
  description = "Number of public subnets (from repo variable SUBNET_PUBLIC_COUNT)"
  type        = number
}

variable "subnet_private_count" {
  description = "Number of private subnets (from repo variable SUBNET_PRIVATE_COUNT)"
  type        = number
}

variable "node_instance_types" {
  description = "EKS managed node group instance types (from repo variable NODE_INSTANCE_TYPES)"
  type        = list(string)
}

variable "node_desired_size" {
  description = "EKS managed node group desired size (from repo variable NODE_DESIRED_SIZE)"
  type        = number
}

variable "node_min_size" {
  description = "EKS managed node group min size (from repo variable NODE_MIN_SIZE)"
  type        = number
}

variable "node_max_size" {
  description = "EKS managed node group max size (from repo variable NODE_MAX_SIZE)"
  type        = number
}

# Not covered by an operator infra-config field / repo variable -- literal default.
variable "kubernetes_version" {
  description = "EKS control plane version"
  type        = string
  default     = "1.35"
}

# Not covered by an operator infra-config field / repo variable -- literal default.
variable "ecr_repository_name" {
  description = "ECR repository name for this application/environment"
  type        = string
  default     = "rtcai-listener-token-test-dev"
}

# GitHub Actions role bootstrapped by the EC2 agent -- granted EKS cluster access
# via an access entry so the deploy workflow can operate on the cluster.
variable "github_actions_role_arn" {
  description = "IAM role ARN assumed by GitHub Actions via OIDC"
  type        = string
  default     = "arn:aws:iam::478546323821:role/github-actions-rtcai-listener-token-test-dev-deploy"
}
