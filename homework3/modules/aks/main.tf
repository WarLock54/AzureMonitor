resource "azurerm_kubernetes_cluster" "main" {
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version

  # System (Linux) Node Pool
  default_node_pool {
    name                 = var.linux_node_pool.name
    node_count           = var.linux_node_pool.node_count
    vm_size              = var.linux_node_pool.vm_size
    os_disk_size_gb      = var.linux_node_pool.os_disk_size_gb
    max_pods             = var.linux_node_pool.max_pods
    type                 = "VirtualMachineScaleSets"
    min_count            = var.linux_node_pool.min_count
    max_count            = var.linux_node_pool.max_count
    os_sku               = "Ubuntu"
    auto_scaling_enabled = true
    node_labels = {
      "nodepool-type" = "system"
      "environment"   = "production"
      "os"            = "linux"
    }
  }

  identity {
    type = "SystemAssigned"
  }

  # Network profile
  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure"
    load_balancer_sku = "standard"
  }

  # Enable OMS agent for Container Insights
  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  # Windows profile
  windows_profile {
    admin_username = var.windows_admin.username
    admin_password = var.windows_admin.password
  }

  # Azure Monitor metrics (Managed Prometheus)
  monitor_metrics {}

  # OIDC + Workload Identity
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Azure Policy
  azure_policy_enabled = true

  # Key Vault secrets provider
  key_vault_secrets_provider {
    secret_rotation_enabled = true
  }

  tags = var.tags
}

# Windows Node Pool
resource "azurerm_kubernetes_cluster_node_pool" "windows" {
  name                  = var.windows_node_pool.name
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size               = var.windows_node_pool.vm_size
  node_count            = var.windows_node_pool.node_count
  os_type               = "Windows"
  os_sku                = "Windows2022"
  os_disk_size_gb       = var.windows_node_pool.os_disk_size_gb
  mode                  = "User"

  node_labels = {
    "nodepool-type" = "user"
    "environment"   = "production"
    "os"            = "windows"
  }

  node_taints = [
    "os=windows:NoSchedule"
  ]

  tags = var.tags
}
