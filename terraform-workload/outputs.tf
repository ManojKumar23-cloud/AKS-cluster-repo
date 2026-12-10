output "application_service_name" {
  description = "Kubernetes service name"
  value       = kubernetes_service.nginx_service.metadata[0].name
}

output "application_external_ip" {
  description = "External IP assigned to the application"
  value = try(
    kubernetes_service.nginx_service.status[0].load_balancer[0].ingress[0].ip,
    "External IP is being provisioned"
  )
}

output "application_image" {
  description = "Container image deployed in AKS"
  value       = var.container_image
}