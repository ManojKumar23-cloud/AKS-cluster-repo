variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Existing Azure resource group"
  type        = string
  default     = "rg-aks-terraform"
}

variable "aks_cluster_name" {
  description = "Existing AKS cluster name"
  type        = string
  default     = "aks-terraform-demo"
}

variable "container_image" {
  description = "Nginx image stored in ACR"
  type        = string
}

variable "replica_count" {
  description = "Number of Nginx replicas"
  type        = number
  default     = 2
}