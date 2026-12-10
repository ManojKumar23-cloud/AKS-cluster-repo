resource "terraform_data" "application_deployment" {
  triggers_replace = [
    azurerm_kubernetes_cluster.aks.id,
    azurerm_container_registry.acr.login_server,
    azurerm_role_assignment.acr_pull.id,
    filesha256("${path.root}/application/Dockerfile"),
    filesha256("${path.root}/application/index.html"),
    filesha256("${path.root}/kubernetes/deployment.yaml"),
    filesha256("${path.root}/kubernetes/service.yaml"),
    filesha256("${path.root}/scripts/deploy-aks-app.ps1")
  ]

  depends_on = [
    azurerm_kubernetes_cluster.aks,
    azurerm_role_assignment.acr_pull
  ]

  provisioner "local-exec" {
    interpreter = [
      "PowerShell",
      "-NoProfile",
      "-ExecutionPolicy",
      "Bypass",
      "-Command"
    ]

    command = "& '${path.root}/scripts/deploy-aks-app.ps1' -SubscriptionId '${var.subscription_id}' -ResourceGroupName '${var.resource_group_name}' -AksClusterName '${var.aks_cluster_name}' -AcrName '${azurerm_container_registry.acr.name}' -AcrLoginServer '${azurerm_container_registry.acr.login_server}'"
  }
}