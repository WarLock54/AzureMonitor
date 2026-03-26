variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "cluster_name" { type = string }
variable "dns_prefix" { type = string }
variable "kubernetes_version" { type = string }
variable "log_analytics_workspace_id" { type = string }

variable "linux_node_pool" {
  type = object({
    name            = string
    node_count      = number
    vm_size         = string
    os_disk_size_gb = number
    max_pods        = number
    min_count       = number
    max_count       = number
  })
}

variable "windows_node_pool" {
  type = object({
    name            = string
    node_count      = number
    vm_size         = string
    os_disk_size_gb = number
  })
}

variable "windows_admin" {
  type = object({
    username = string
    password = string
  })
  sensitive = true
}

variable "tags" { type = map(string) }