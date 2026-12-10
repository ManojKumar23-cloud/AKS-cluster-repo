variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "Central India"
}

variable "resource_group_name" {
  type    = string
  default = "AKS-terraform-RG"
}

variable "aks_cluster_name" {
  type    = string
  default = "AKS-terraform-demo"
}

variable "node_count" {
  type    = number
  default = 1
}

variable "node_vm_size" {
  type    = string
  default = "Standard_D2ls_v5"
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["172.16.0.0/16"]
}

variable "aks_subnet_prefixes" {
  type    = list(string)
  default = ["172.16.1.0/24"]
}

variable "pod_cidr" {
  type    = string
  default = "172.20.0.0/16"
}

variable "service_cidr" {
  type    = string
  default = "172.21.0.0/16"
}

variable "acr_name_prefix" {
  type    = string
  default = "aksdemomk"
}

variable "replica_count" {
  type    = number
  default = 2
}