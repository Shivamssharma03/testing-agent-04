terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Terraform state bucket and GitHub Actions OIDC role were bootstrapped by
  # the EC2 devops agent. The bucket is shared across every environment of
  # this repo - only the key below is environment-scoped.
  backend "s3" {
    bucket       = "devops-ai-tfstate-478546323821"
    key          = "devops-agent-test/dev/terraform.tfstate"
    region       = "us-west-2"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = var.aws_region
}
