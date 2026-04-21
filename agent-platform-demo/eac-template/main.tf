resource "aws_ecr_repository" "this" {
  name                 = var.service_name
  image_tag_mutability = "MUTABLE"
  force_delete         = true
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/local/${var.service_name}"
  retention_in_days = 7
}

resource "kubernetes_namespace" "this" {
  metadata {
    name = var.k8s_namespace
    labels = {
      "app.kubernetes.io/managed-by" = "platform-eac-template"
    }
  }
}
