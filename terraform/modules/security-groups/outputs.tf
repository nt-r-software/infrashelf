output "edge_security_group_id" {
  value = aws_security_group.edge.id
}

output "app_security_group_id" {
  value = aws_security_group.app.id
}
