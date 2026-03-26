variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-aks-homework3"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "cluster_name" {
  description = "AKS cluster name"
  type        = string
  default     = "aks-homework3"
}

variable "dns_prefix" {
  description = "DNS prefix for AKS"
  type        = string
  default     = "akshw3"
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.31"
}

variable "linux_node_pool" {
  description = "Linux system node pool configuration"
  type = object({
    name            = string
    node_count      = number
    vm_size         = string
    os_disk_size_gb = number
    max_pods        = number
    min_count       = number
    max_count       = number
  })
  default = {
    name            = "systempool"
    node_count      = 2
    vm_size         = "Standard_DS2_v2"
    os_disk_size_gb = 128
    max_pods        = 110
    min_count       = 1
    max_count       = 3
  }
}

variable "windows_node_pool" {
  description = "Windows user node pool configuration"
  type = object({
    name            = string
    node_count      = number
    vm_size         = string
    os_disk_size_gb = number
  })
  default = {
    name            = "winpool"
    node_count      = 1
    vm_size         = "Standard_DS2_v2"
    os_disk_size_gb = 128
  }
}

variable "windows_admin" {
  description = "Windows admin credentials"
  type = object({
    username = string
    password = string
  })
  default = {
    username = "winadmin"
    password = "P@ssw0rd1234!"
  }
  sensitive = true
}

variable "alert_email" {
  description = "Email address for alerts"
  type        = string
  default     = "admin@yourdomain.com"
}

variable "azure_monitor_workspace_name" {
  description = "Azure Monitor Workspace (Managed Prometheus) name"
  type        = string
  default     = "amw-homework3"
}

variable "grafana_name" {
  description = "Azure Managed Grafana instance name"
  type        = string
  default     = "grafana-homework3"
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default = {
    environment = "homework3"
    project     = "azure-monitor"
    owner       = "student"
  }
}
