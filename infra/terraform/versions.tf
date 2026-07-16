terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # Reuses the S3 bucket + state key already provisioned for this application/env.
  # Do not change bucket/key here without coordinating a state migration.
  backend "s3" {
    bucket       = "tfstate-rtcai-listener-token-test-us-west-2-478546323821"
    key          = "dev/terraform.tfstate"
    region       = "us-west-2"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Application = "rtcai-listener-token-test"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}
