# Resource Group
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_log_analytics_workspace" "aks" {
  name                = "law-${var.cluster_name}-pre"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

module "aks" {
  source                     = "./modules/aks"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  cluster_name               = var.cluster_name
  dns_prefix                 = var.dns_prefix
  kubernetes_version         = var.kubernetes_version
  linux_node_pool            = var.linux_node_pool
  windows_node_pool          = var.windows_node_pool
  windows_admin              = var.windows_admin
  log_analytics_workspace_id = azurerm_log_analytics_workspace.aks.id
  tags                       = var.tags
}

module "monitoring" {
  source                       = "./modules/monitoring"
  resource_group_name          = azurerm_resource_group.main.name
  location                     = azurerm_resource_group.main.location
  cluster_name                 = var.cluster_name
  aks_cluster_id               = module.aks.cluster_id
  aks_cluster_name             = module.aks.cluster_name
  node_resource_group          = module.aks.node_resource_group
  alert_email                  = var.alert_email
  azure_monitor_workspace_name = var.azure_monitor_workspace_name
  tags                         = var.tags
  depends_on                   = [module.aks]
}

module "grafana" {
  source                           = "./modules/grafana"
  resource_group_name              = azurerm_resource_group.main.name
  location                         = azurerm_resource_group.main.location
  grafana_name                     = var.grafana_name
  azure_monitor_workspace_id       = module.monitoring.azure_monitor_workspace_id
  azure_monitor_workspace_endpoint = module.monitoring.azure_monitor_workspace_endpoint
  tags                             = var.tags
  depends_on                       = [module.monitoring]
}