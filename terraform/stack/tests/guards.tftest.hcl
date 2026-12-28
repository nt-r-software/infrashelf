# Input guards. Run with -var-file=environments/dev.tfvars.json
mock_provider "aws" {
  override_during = plan

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::mock-bucket"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:us-east-1:000000000000:key/mock"
    }
  }
}

run "rejects_world_ingress" {
  command = plan

  module {
    source = "../modules/security-groups"
  }

  variables {
    name              = "t"
    vpc_id            = "vpc-mock"
    s3_prefix_list_id = "pl-mock"
    ingress_cidrs     = ["0.0.0.0/0"]
  }

  expect_failures = [var.ingress_cidrs]
}

run "rejects_wildcard_prefix" {
  command = plan

  module {
    source = "../modules/app-iam"
  }

  variables {
    name          = "t"
    bucket_arn    = "arn:aws:s3:::mock-bucket"
    kms_key_arn   = "arn:aws:kms:us-east-1:000000000000:key/mock"
    object_prefix = "*"
  }

  expect_failures = [var.object_prefix]
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "staging"
  }

  expect_failures = [var.environment]
}
