output "dashboard_id" {
  value = azurerm_portal_dashboard.dashboard.id
}

output "workbook_id" {
  value = azurerm_application_insights_workbook.workbook.id
}

output "action_group_id" {
  value = azurerm_monitor_action_group.ag.id
}
