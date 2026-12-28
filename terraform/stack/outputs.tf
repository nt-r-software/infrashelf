output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.network.private_subnet_ids
}

output "edge_security_group_id" {
  value = module.security_groups.edge_security_group_id
}

output "app_security_group_id" {
  value = module.security_groups.app_security_group_id
}

output "bucket_name" {
  value = module.bucket.bucket_name
}

output "app_role_arn" {
  value = module.app_iam.role_arn
}

output "launch_template_id" {
  value = module.ec2_profile.launch_template_id
}
