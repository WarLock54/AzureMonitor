# TASK 3.4 – Azure Monitor Workbook
resource "azurerm_application_insights_workbook" "main" {
  name                = "00000000-0000-0000-0000-000000000001"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  display_name        = "VM Performance & Health Workbook"
  tags                = var.tags

  data_json = templatefile("${path.module}/workbook.tpl.json", {
    law_id        = azurerm_log_analytics_workspace.main.id
    win_vm_id     = azurerm_windows_virtual_machine.main.id
    linux_vm_id   = azurerm_linux_virtual_machine.main.id
    win_vm_name   = azurerm_windows_virtual_machine.main.name
    linux_vm_name = azurerm_linux_virtual_machine.main.name
  })
}
