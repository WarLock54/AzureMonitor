output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "aks_cluster_name" {
  value = module.aks.cluster_name
}

output "aks_cluster_id" {
  value = module.aks.cluster_id
}

output "kube_config_command" {
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${module.aks.cluster_name}"
  description = "Command to configure kubectl"
}

output "log_analytics_workspace_id" {
  value = module.monitoring.log_analytics_workspace_id
}

output "azure_monitor_workspace_id" {
  value = module.monitoring.azure_monitor_workspace_id
}

output "grafana_endpoint" {
  value = module.grafana.grafana_endpoint
}

output "grafana_id" {
  value = module.grafana.grafana_id
}

output "dashboard_url" {
  value       = "https://portal.azure.com/#resource${module.monitoring.dashboard_id}"
  description = "Azure Portal Dashboard URL"
}

output "workbook_id" {
  value = module.monitoring.workbook_id
}
