variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "grafana_name" { type = string }
variable "azure_monitor_workspace_id" { type = string }
variable "azure_monitor_workspace_endpoint" { type = string }
variable "tags" { type = map(string) }