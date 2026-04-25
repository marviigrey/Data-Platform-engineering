terraform {
  backend "s3" {
    bucket       = "finstream-terraform-state-688600819893"
    key          = "vpc/terraform.tfstate"
    region       = "us-west-2"
    use_lockfile = true
    encrypt      = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.39.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

