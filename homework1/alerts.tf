# ─────────────────────────────────────────
# TASK 3 – Action Group (email notifications)
# ─────────────────────────────────────────
resource "azurerm_monitor_action_group" "main" {
  name                = "${var.prefix}-ag"
  resource_group_name = azurerm_resource_group.main.name
  short_name          = "azmon-ag"
  tags                = var.tags

  email_receiver {
    name                    = "admin-email"
    email_address           = var.alert_email
    use_common_alert_schema = true
  }
}

# ─────────────────────────────────────────
# TASK 3.1 – Scheduled Query (Kusto / Log Analytics) Alerts
# ─────────────────────────────────────────

# High CPU – Log Alert (Perf table)
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "high_cpu" {
  name                = "${var.prefix}-alert-high-cpu-log"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = var.tags

  scopes                  = [azurerm_log_analytics_workspace.main.id]
  description             = "Alert when average CPU > 80% for 5 minutes"
  severity                = 2
  enabled                 = true
  evaluation_frequency    = "PT5M"
  window_duration         = "PT15M"
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      Perf
      | where ObjectName == "Processor" and CounterName == "% Processor Time" and InstanceName == "_Total"
      | summarize AvgCPU = avg(CounterValue) by Computer, bin(TimeGenerated, 5m)
      | where AvgCPU > 80
    KQL

    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }
}

# Low Available Memory – Log Alert
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "low_memory" {
  name                = "${var.prefix}-alert-low-memory-log"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = var.tags

  scopes                  = [azurerm_log_analytics_workspace.main.id]
  description             = "Alert when available memory < 500 MB"
  severity                = 2
  enabled                 = true
  evaluation_frequency    = "PT5M"
  window_duration         = "PT15M"
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      Perf
      | where ObjectName == "Memory" and CounterName == "Available MBytes"
      | summarize AvgMemMB = avg(CounterValue) by Computer, bin(TimeGenerated, 5m)
      | where AvgMemMB < 500
    KQL

    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }
}

# Low Disk Free Space – Log Alert
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "low_disk" {
  name                = "${var.prefix}-alert-low-disk-log"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = var.tags

  scopes                  = [azurerm_log_analytics_workspace.main.id]
  description             = "Alert when disk free space < 5 GB"
  severity                = 2
  enabled                 = true
  evaluation_frequency    = "PT15M"
  window_duration         = "PT30M"
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      Perf
      | where ObjectName == "LogicalDisk" and CounterName == "Free Megabytes" and InstanceName == "_Total"
      | summarize AvgFreeMB = avg(CounterValue) by Computer, bin(TimeGenerated, 15m)
      | where AvgFreeMB < 5120
    KQL

    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }
}

# Critical Windows Events – Log Alert
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "critical_events" {
  name                = "${var.prefix}-alert-critical-events-log"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = var.tags

  scopes                  = [azurerm_log_analytics_workspace.main.id]
  description             = "Alert on Windows Error/Critical events in System or Application logs"
  severity                = 1
  enabled                 = true
  evaluation_frequency    = "PT5M"
  window_duration         = "PT15M"
  auto_mitigation_enabled = true

  criteria {
    query = <<-KQL
      Event
      | where EventLevelName in ("Error", "Critical")
      | where EventLog in ("System", "Application")
      | summarize Count = count() by Computer, EventLog, bin(TimeGenerated, 5m)
      | where Count > 0
    KQL

    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }
}

# ─────────────────────────────────────────
# TASK 3.2 – Metric Alert Rules
# ─────────────────────────────────────────

# Windows VM – CPU Metric Alert
resource "azurerm_monitor_metric_alert" "win_cpu_metric" {
  name                = "${var.prefix}-metric-win-cpu"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_windows_virtual_machine.main.id]
  description         = "Windows VM CPU percentage > 85%"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 85
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Linux VM – CPU Metric Alert
resource "azurerm_monitor_metric_alert" "linux_cpu_metric" {
  name                = "${var.prefix}-metric-linux-cpu"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_linux_virtual_machine.main.id]
  description         = "Linux VM CPU percentage > 85%"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 85
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Windows VM – Available Memory Bytes Metric Alert
resource "azurerm_monitor_metric_alert" "win_memory_metric" {
  name                = "${var.prefix}-metric-win-mem"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_windows_virtual_machine.main.id]
  description         = "Windows VM available memory < 500 MB"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Available Memory Bytes"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 524288000 # 500 MB in bytes
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Linux VM – Available Memory Bytes Metric Alert
resource "azurerm_monitor_metric_alert" "linux_memory_metric" {
  name                = "${var.prefix}-metric-linux-mem"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_linux_virtual_machine.main.id]
  description         = "Linux VM available memory < 500 MB"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Available Memory Bytes"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 524288000
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Windows VM – OS Disk IOPS Metric Alert
# Doğru metric adı: "OS Disk Read Operations/Sec" (OS Disk Operations/Sec yok)
resource "azurerm_monitor_metric_alert" "win_disk_iops" {
  name                = "${var.prefix}-metric-win-disk-iops"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_windows_virtual_machine.main.id]
  description         = "Windows VM OS Disk Read IOPS > 3000"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "OS Disk Read Operations/Sec"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 3000
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Windows VM – OS Disk Write IOPS Metric Alert
resource "azurerm_monitor_metric_alert" "win_disk_write_iops" {
  name                = "${var.prefix}-metric-win-disk-write-iops"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_windows_virtual_machine.main.id]
  description         = "Windows VM OS Disk Write IOPS > 3000"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "OS Disk Write Operations/Sec"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 3000
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Linux VM – Network Out Total Metric Alert
resource "azurerm_monitor_metric_alert" "linux_network_out" {
  name                = "${var.prefix}-metric-linux-netout"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_linux_virtual_machine.main.id]
  description         = "Linux VM Network Out > 1 GB in 15 min window"
  severity            = 3
  frequency           = "PT15M"
  window_size         = "PT1H"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Network Out Total"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 1073741824 # 1 GB
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}
