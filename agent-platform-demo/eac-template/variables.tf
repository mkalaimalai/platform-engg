variable "service_name" {
  type        = string
  description = "Microservice name — used for ECR repo + log group + k8s namespace slug"
}

variable "localstack_endpoint" {
  type    = string
  default = "http://localhost:4566"
}

variable "image_uri" {
  type    = string
  default = ""
}

variable "k8s_namespace" {
  type    = string
  default = "platform-demo"
}

variable "k3d_context" {
  type    = string
  default = "k3d-platform-demo"
}
