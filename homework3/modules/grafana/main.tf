data "azurerm_client_config" "current" {}

###############################################
# Azure Managed Grafana
###############################################
resource "azurerm_dashboard_grafana" "main" {
  name                              = var.grafana_name
  resource_group_name               = var.resource_group_name
  location                          = var.location
  api_key_enabled                   = true
  deterministic_outbound_ip_enabled = true
  public_network_access_enabled     = true
  sku                               = "Standard"
  zone_redundancy_enabled           = false
  grafana_major_version             = 11

  azure_monitor_workspace_integrations {
    resource_id = var.azure_monitor_workspace_id
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

###############################################
# Role Assignments for Grafana → Azure Monitor
###############################################
resource "azurerm_role_assignment" "grafana_monitoring_reader" {
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  role_definition_name = "Monitoring Reader"
  principal_id         = azurerm_dashboard_grafana.main.identity[0].principal_id
}

resource "azurerm_role_assignment" "grafana_monitor_data_reader" {
  scope                = var.azure_monitor_workspace_id
  role_definition_name = "Monitoring Data Reader"
  principal_id         = azurerm_dashboard_grafana.main.identity[0].principal_id
}

resource "azurerm_role_assignment" "grafana_admin_current_user" {
  scope                = azurerm_dashboard_grafana.main.id
  role_definition_name = "Grafana Admin"
  principal_id         = data.azurerm_client_config.current.object_id
}