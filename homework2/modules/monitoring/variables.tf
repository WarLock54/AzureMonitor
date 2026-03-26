variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
}

variable "location" {
  description = "Azure region for all resources"
  type        = string
}

variable "prefix" {
  description = "Short prefix used in resource names"
  type        = string
}

variable "suffix" {
  description = "Random suffix to ensure globally unique names"
  type        = string
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
}

variable "app_insights_id" {
  description = "Resource ID of the Application Insights instance (created in root)"
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics Workspace (created in root)"
  type        = string
}

variable "webapp_id" {
  description = "Resource ID of the Web App (used as alert scope)"
  type        = string
}

variable "webapp_name" {
  description = "Name of the Web App (used in dashboard labels)"
  type        = string
}

variable "webapp_url" {
  description = "Default hostname of the Web App (used in availability test URL)"
  type        = string
}

variable "service_plan_id" {
  description = "Resource ID of the App Service Plan (used as alert scope for CPU/Memory)"
  type        = string
}

variable "action_group_email" {
  description = "E-mail address that receives alert notifications"
  type        = string
}
