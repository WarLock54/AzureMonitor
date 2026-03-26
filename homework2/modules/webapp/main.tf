# TASK 1 – Web App with ASP.NET v4.8 runtime stack
# TASK 2 – App Settings: DefaultConnectionString + AppInsights key

resource "azurerm_service_plan" "plan" {
  name                = "${var.prefix}-plan-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Windows"
  sku_name            = "S1" # Standard S1 – supports deployment slots & autoscale

  tags = var.tags
}

resource "azurerm_windows_web_app" "app" {
  name                = "${var.prefix}-app-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.plan.id

  https_only = true

  site_config {
    # TASK 1 – ASP.NET v4.8 runtime stack
    application_stack {
      current_stack  = "dotnet"
      dotnet_version = "v4.0" # Azure maps "ASP.NET 4.8" to dotnet v4.0 in ARM
    }

    always_on         = true
    use_32_bit_worker = false
  }

  # TASK 2 – Connection string: name must be "DefaultConnectionString"
  connection_string {
    name  = "DefaultConnectionString"
    type  = "SQLAzure"
    value = var.sql_connection_string
  }

  # TASK 2 – App settings (AppInsights key)
  app_settings = {
    "Keys:ApplicationInsights:InstrumentationKey" = var.appinsights_instrumentation_key
    "APPINSIGHTS_INSTRUMENTATIONKEY"              = var.appinsights_instrumentation_key
    "ApplicationInsightsAgent_EXTENSION_VERSION"  = "~2"
    "WEBSITE_RUN_FROM_PACKAGE"                    = "1"
  }

  tags = var.tags
}
