# The variables below have no default because their real values are supplied
# at pipeline runtime as TF_VAR_* (exported from GitHub Actions repository
# variables in infra-plan.yml / infra-apply.yml) - see infra-config.yaml on
# the EC2 agent host for the operator-maintained sizing values.

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
}

variable "node_instance_types" {
  description = "Candidate EC2 instance types. The first entry is used as the launch template instance_type."
  type        = list(string)
}

variable "desired_size" {
  description = "Desired number of instances in the Auto Scaling Group."
  type        = number
}

variable "min_size" {
  description = "Minimum number of instances in the Auto Scaling Group."
  type        = number
}

variable "max_size" {
  description = "Maximum number of instances in the Auto Scaling Group."
  type        = number
}

variable "subnet_public_count" {
  description = "Number of public subnets to create for the ALB."
  type        = number
}

variable "subnet_private_count" {
  description = "Number of private subnets to create for the EC2 instances."
  type        = number
}

# Everything below is not covered by the GitHub Actions repository variables,
# so it keeps a literal built-in default per the platform instructions.

variable "application_name" {
  description = "Application name used for resource naming and tags."
  type        = string
  default     = "devops-agent-test"
}

variable "environment" {
  description = "Deployment environment name used for resource naming and tags."
  type        = string
  default     = "dev"
}

variable "app_port" {
  description = "Port the application listens on."
  type        = number
  default     = 3000
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC created for this application. Operator may override for a fresh environment."
  type        = string
  default     = "10.60.0.0/16"
}
