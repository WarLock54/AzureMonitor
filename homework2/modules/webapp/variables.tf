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

variable "sql_connection_string" {
  description = "ADO.NET connection string injected as the DefaultConnectionString connection string setting"
  type        = string
  sensitive   = true
}

variable "appinsights_instrumentation_key" {
  description = "Application Insights instrumentation key injected as Keys:ApplicationInsights:InstrumentationKey app setting"
  type        = string
  sensitive   = true
}
