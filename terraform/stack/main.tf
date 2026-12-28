locals {
  name = "infrashelf-${var.environment}"
}

module "network" {
  source = "../modules/network"

  name               = local.name
  region             = var.region
  vpc_cidr           = var.vpc_cidr
  subnets            = var.subnets
  enable_nat_gateway = var.enable_nat_gateway
}

module "security_groups" {
  source = "../modules/security-groups"

  name                        = local.name
  vpc_id                      = module.network.vpc_id
  app_port                    = var.app_port
  ingress_cidrs               = var.ingress_cidrs
  s3_prefix_list_id           = module.network.s3_prefix_list_id
  allow_internet_https_egress = var.enable_nat_gateway
}

module "bucket" {
  source = "../modules/encrypted-bucket"

  bucket_name              = var.bucket_name
  noncurrent_version_days  = var.noncurrent_version_days
  kms_deletion_window_days = var.kms_deletion_window_days
}

module "app_iam" {
  source = "../modules/app-iam"

  name          = local.name
  bucket_arn    = module.bucket.bucket_arn
  kms_key_arn   = module.bucket.kms_key_arn
  object_prefix = var.object_prefix
}

module "ec2_profile" {
  source = "../modules/ec2-profile"

  name                  = local.name
  ami_id                = var.ami_id
  instance_type         = var.instance_type
  root_volume_gib       = var.root_volume_gib
  security_group_id     = module.security_groups.app_security_group_id
  instance_profile_name = module.app_iam.instance_profile_name
}
