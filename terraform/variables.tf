variable "subscription_id" {
  description = "Azure subscription ID used for this deployment."
  type        = string
}

variable "location" {
  description = "Azure region for the lab resources."
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Resource group name."
  type        = string
  default     = "rg-aks-terraform"
}

variable "aks_cluster_name" {
  description = "AKS cluster name."
  type        = string
  default     = "aks-terraform-demo"
}

variable "node_count" {
  description = "Initial number of AKS worker nodes."
  type        = number
  default     = 2

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 5
    error_message = "For this lab, node_count must be between 1 and 5."
  }
}

variable "node_vm_size" {
  description = "VM size for AKS worker nodes. Confirm regional availability and quota."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "vnet_address_space" {
  description = "Virtual network CIDR."
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "aks_subnet_prefixes" {
  description = "Subnet CIDR assigned to AKS nodes."
  type        = list(string)
  default     = ["10.10.1.0/24"]
}

variable "pod_cidr" {
  description = "Pod address range for Azure CNI Overlay; must not overlap with VNet or service CIDR."
  type        = string
  default     = "10.244.0.0/16"
}

variable "service_cidr" {
  description = "Kubernetes service address range; must not overlap with VNet or pod CIDR."
  type        = string
  default     = "10.20.0.0/16"
}

variable "acr_name_prefix" {
  description = "Lowercase alphanumeric prefix for globally unique ACR name (5-30 characters)."
  type        = string
  default     = "aksdemomk"
}
