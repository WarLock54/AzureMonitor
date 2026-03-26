# ═════════════════════════════════════════════════════════════════════════════
# TASK 3 – Monitoring
#   3.1  Availability test + alert
#   3.2  Alert rule – Kusto (Log Analytics) query (server errors)
#   3.3  Alert rule – Metric (response time)
#   3.4  Metric alerts – Service Plan CPU + Memory / Web App HTTP 5xx
#   3.5  Shared Dashboard
#   3.6  Workbook
#
# NOT: azurerm_log_analytics_workspace ve azurerm_application_insights
#      root main.tf'te tanımlı; bu modül id'lerini variable olarak alır.
# ═════════════════════════════════════════════════════════════════════════════

data "azurerm_subscription" "current" {}

# ── Action Group ──────────────────────────────────────────────────────────────
resource "azurerm_monitor_action_group" "ag" {
  name                = "${var.prefix}-ag-${var.suffix}"
  resource_group_name = var.resource_group_name
  short_name          = "partsag"

  email_receiver {
    name                    = "ops-email"
    email_address           = var.action_group_email
    use_common_alert_schema = true
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.1 – Availability Test + Alert
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_application_insights_standard_web_test" "avail" {
  name                    = "${var.prefix}-avail-${var.suffix}"
  resource_group_name     = var.resource_group_name
  location                = var.location
  application_insights_id = var.app_insights_id

  geo_locations = [
    "emea-nl-ams-azr",
    "emea-gb-db3-azr",
    "us-ca-sjc-azr",
    "us-va-ash-azr",
    "apac-sg-sin-azr",
  ]

  request {
    url = "https://${var.webapp_url}"
  }

  validation_rules {
    expected_status_code = 200
    ssl_check_enabled    = true
  }

  frequency     = 300
  timeout       = 30
  enabled       = true
  retry_enabled = true

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "avail_alert" {
  name                = "${var.prefix}-alert-availability-${var.suffix}"
  resource_group_name = var.resource_group_name
  scopes              = [var.app_insights_id]
  description         = "Fires when availability drops below 100% from multiple locations"
  severity            = 1
  frequency           = "PT5M"
  window_size         = "PT15M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Insights/components"
    metric_name      = "availabilityResults/availabilityPercentage"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 100

    dimension {
      name     = "availabilityResult/name"
      operator = "Include"
      values   = ["*"]
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.ag.id
  }

  tags = var.tags
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.2 – Scheduled Query (Kusto) Alert – 5xx server errors
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "server_errors" {
  name                = "${var.prefix}-alert-servererrors-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  scopes              = [var.app_insights_id]
  description         = "Triggers when 5xx failures exceed 5 in the last 5 minutes"
  severity            = 1
  enabled             = true

  evaluation_frequency = "PT5M"
  window_duration      = "PT5M"

  criteria {
    query = <<-KQL
      requests
      | where timestamp > ago(5m)
      | where resultCode startswith "5"
      | summarize FailedRequests = count()
    KQL

    time_aggregation_method = "Count"
    threshold               = 5
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.ag.id]
  }

  tags = var.tags
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.3 – Metric Alert – response time (near real-time, PT1M)
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_monitor_metric_alert" "response_time" {
  name                = "${var.prefix}-alert-responsetime-${var.suffix}"
  resource_group_name = var.resource_group_name
  scopes              = [var.webapp_id]
  description         = "Fires when average HTTP response time exceeds 3 seconds"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "HttpResponseTime"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 3
  }

  action {
    action_group_id = azurerm_monitor_action_group.ag.id
  }

  tags = var.tags
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.4 – Resource utilisation alerts
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_monitor_metric_alert" "cpu_high" {
  name                = "${var.prefix}-alert-cpu-${var.suffix}"
  resource_group_name = var.resource_group_name
  scopes              = [var.service_plan_id]
  description         = "Service Plan CPU > 80% for 5 minutes"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Web/serverfarms"
    metric_name      = "CpuPercentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.ag.id
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "memory_high" {
  name                = "${var.prefix}-alert-memory-${var.suffix}"
  resource_group_name = var.resource_group_name
  scopes              = [var.service_plan_id]
  description         = "Service Plan memory > 80% for 5 minutes"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Web/serverfarms"
    metric_name      = "MemoryPercentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.ag.id
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "http5xx" {
  name                = "${var.prefix}-alert-http5xx-${var.suffix}"
  resource_group_name = var.resource_group_name
  scopes              = [var.webapp_id]
  description         = "Web App HTTP 5xx errors > 10 in 5 minutes"
  severity            = 1
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "Http5xx"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 10
  }

  action {
    action_group_id = azurerm_monitor_action_group.ag.id
  }

  tags = var.tags
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.5 – Shared Dashboard
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_portal_dashboard" "dashboard" {
  name                = "${var.prefix}-dashboard-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location

  tags = merge(var.tags, {
    "hidden-title" = "PartsUnlimited – Operations Dashboard"
  })

  dashboard_properties = templatefile("${path.module}/dashboard.tftpl", {
    subscription_id     = data.azurerm_subscription.current.subscription_id
    resource_group_name = var.resource_group_name
    webapp_id           = var.webapp_id
    webapp_name         = var.webapp_name
    service_plan_id     = var.service_plan_id
    ai_id               = var.app_insights_id
    law_id              = var.log_analytics_workspace_id
    location            = var.location
  })
}

# ─────────────────────────────────────────────────────────────────────────────
# 3.6 – Workbook
# ─────────────────────────────────────────────────────────────────────────────
resource "random_uuid" "workbook_id" {}

resource "azurerm_application_insights_workbook" "workbook" {
  name                = random_uuid.workbook_id.result
  resource_group_name = var.resource_group_name
  location            = var.location
  display_name        = "PartsUnlimited – Performance & Health Workbook"

  data_json = templatefile("${path.module}/workbook.tftpl", {
    ai_id  = var.app_insights_id
    law_id = var.log_analytics_workspace_id
  })

  tags = var.tags
}
