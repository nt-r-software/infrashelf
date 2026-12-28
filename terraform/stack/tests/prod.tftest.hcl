# Run with -var-file=environments/prod.tfvars.json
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

run "prod_profile_loads" {
  command = plan

  assert {
    condition     = output.bucket_name == "infrashelf-prod-fictional-000000000000"
    error_message = "Prod var-file was not loaded."
  }
}

run "one_nat_per_az" {
  command = plan

  module {
    source = "../modules/network"
  }

  variables {
    name = "t"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 2 && length(aws_route.nat) == 2
    error_message = "Prod needs one NAT gateway and route per AZ."
  }
}

run "prod_retention" {
  command = plan

  module {
    source = "../modules/encrypted-bucket"
  }

  assert {
    condition     = aws_kms_key.this.deletion_window_in_days == 30
    error_message = "Prod keeps the longest key recovery window."
  }
}
