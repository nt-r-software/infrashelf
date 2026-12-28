terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}

provider "aws" {
  region = var.region

  # Placeholder account: a plan or apply against any real account is refused.
  allowed_account_ids = ["000000000000"]

  default_tags {
    tags = {
      Project     = "infrashelf"
      Environment = var.environment
      DataClass   = "fictional-demo"
    }
  }
}
