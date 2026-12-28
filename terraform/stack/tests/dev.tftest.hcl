# Run with -var-file=environments/dev.tfvars.json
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

run "dev_private_and_low_cost" {
  command = plan

  assert {
    condition     = length(output.private_subnet_ids) == 2 && length(output.public_subnet_ids) == 2
    error_message = "Expected two subnet pairs."
  }

  assert {
    condition     = output.bucket_name == "infrashelf-dev-fictional-000000000000"
    error_message = "Dev var-file was not loaded."
  }
}

run "network_has_no_nat" {
  command = plan

  module {
    source = "../modules/network"
  }

  variables {
    name = "t"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_route.nat) == 0
    error_message = "Dev must not create NAT gateways."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : !s.map_public_ip_on_launch])
    error_message = "Subnets must not assign public IPs."
  }
}

run "app_reaches_only_s3" {
  command = plan

  module {
    source = "../modules/security-groups"
  }

  variables {
    name              = "t"
    vpc_id            = "vpc-mock"
    s3_prefix_list_id = "pl-mock"
  }

  assert {
    condition     = length(aws_vpc_security_group_egress_rule.app_to_internet) == 0
    error_message = "Dev app must have no internet egress."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.app_from_edge.cidr_ipv4 == null && aws_vpc_security_group_ingress_rule.app_from_edge.from_port == 8080
    error_message = "App ingress must come from the edge group only."
  }
}

run "bucket_is_encrypted_and_private" {
  command = plan

  module {
    source = "../modules/encrypted-bucket"
  }

  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).sse_algorithm == "aws:kms"
    error_message = "Bucket must default to SSE-KMS."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "All public access blocks must be on."
  }

  assert {
    condition     = aws_kms_key.this.enable_key_rotation
    error_message = "Key rotation must be on."
  }
}

run "iam_is_least_privilege" {
  command = plan

  module {
    source = "../modules/app-iam"
  }

  variables {
    name        = "t"
    bucket_arn  = "arn:aws:s3:::mock-bucket"
    kms_key_arn = "arn:aws:kms:us-east-1:000000000000:key/mock"
  }

  assert {
    condition = alltrue(flatten([
      for s in jsondecode(aws_iam_role_policy.app.policy).Statement : [
        for v in concat(s.Action, s.Resource) : v != "*" && !endswith(v, ":*")
      ]
    ]))
    error_message = "No wildcard actions or resources."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.app.policy).Statement[1].Resource[0] == "arn:aws:s3:::mock-bucket/app-data/*"
    error_message = "Object access must stay inside the prefix."
  }
}

run "launch_template_is_hardened" {
  command = plan

  module {
    source = "../modules/ec2-profile"
  }

  variables {
    name                  = "t"
    security_group_id     = "sg-mock"
    instance_profile_name = "mock"
  }

  assert {
    condition     = one(aws_launch_template.app.metadata_options).http_tokens == "required"
    error_message = "IMDSv2 must be required."
  }

  assert {
    condition     = tobool(one(one(aws_launch_template.app.block_device_mappings).ebs).encrypted)
    error_message = "Root volume must be encrypted."
  }
}
