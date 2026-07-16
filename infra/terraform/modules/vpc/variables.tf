variable "name" {
  description = "Base name used for tagging VPC resources."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "public_subnet_count" {
  description = "Number of public subnets to create (one per AZ, used by the ALB)."
  type        = number
}

variable "private_subnet_count" {
  description = "Number of private subnets to create (one per AZ, used by the EC2 instances)."
  type        = number
}

variable "tags" {
  description = "Common tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
