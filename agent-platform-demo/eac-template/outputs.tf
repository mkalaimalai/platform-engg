output "ecr_repository_uri" {
  value = aws_ecr_repository.this.repository_url
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.this.name
}

output "k8s_namespace" {
  value = kubernetes_namespace.this.metadata[0].name
}
