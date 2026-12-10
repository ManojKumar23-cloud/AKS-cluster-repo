# Kubernetes Deployment
resource "kubernetes_deployment" "nginx_app" {

  metadata {
    name = "nginx-terraform-app"

    labels = {
      app = "nginx-terraform-app"
    }
  }

  spec {
    replicas = var.replica_count

    selector {
      match_labels = {
        app = "nginx-terraform-app"
      }
    }

    template {
      metadata {
        labels = {
          app = "nginx-terraform-app"
        }
      }

      spec {
        container {
          name  = "nginx"
          image = var.container_image

          port {
            container_port = 80
            protocol       = "TCP"
          }

          resources {
            requests = {
              cpu    = "100m"
              memory = "64Mi"
            }

            limits = {
              cpu    = "250m"
              memory = "128Mi"
            }
          }
        }
      }
    }
  }
}

# Kubernetes LoadBalancer Service
resource "kubernetes_service" "nginx_service" {

  metadata {
    name = "nginx-loadbalancer-service"

    labels = {
      app = "nginx-terraform-app"
    }
  }

  spec {
    selector = {
      app = "nginx-terraform-app"
    }

    port {
      name        = "http"
      port        = 80
      target_port = 80
      protocol    = "TCP"
    }

    type = "LoadBalancer"
  }
}