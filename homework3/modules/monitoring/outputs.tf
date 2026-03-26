output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.main.id
}

output "log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.main.name
}

output "azure_monitor_workspace_id" {
  value = azurerm_monitor_workspace.main.id
}

output "azure_monitor_workspace_endpoint" {
  value = azurerm_monitor_workspace.main.query_endpoint
}

output "action_group_id" {
  value = azurerm_monitor_action_group.aks_alerts.id
}

output "dashboard_id" {
  value = azurerm_portal_dashboard.aks_dashboard.id
}

output "workbook_id" {
  value = azurerm_application_insights_workbook.aks_workbook.id
}