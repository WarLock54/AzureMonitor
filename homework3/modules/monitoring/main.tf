data "azurerm_client_config" "current" {}

###############################################
# 1. Log Analytics Workspace (Container Insights)
###############################################
resource "azurerm_log_analytics_workspace" "main" {
  name                = "law-${var.cluster_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

###############################################
# 2. Container Insights Solution
###############################################
resource "azurerm_log_analytics_solution" "container_insights" {
  solution_name         = "ContainerInsights"
  location              = var.location
  resource_group_name   = var.resource_group_name
  workspace_resource_id = azurerm_log_analytics_workspace.main.id
  workspace_name        = azurerm_log_analytics_workspace.main.name

  plan {
    publisher = "Microsoft"
    product   = "OMSGallery/ContainerInsights"
  }
  tags = var.tags
}

###############################################
# 3. Azure Monitor Workspace (Managed Prometheus)
###############################################
resource "azurerm_monitor_workspace" "main" {
  name                = var.azure_monitor_workspace_name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_monitor_data_collection_endpoint" "prometheus" {
  name                = "dce-prometheus-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "Linux"
  tags                = var.tags
}

resource "azurerm_monitor_data_collection_rule" "prometheus" {
  name                        = "dcr-prometheus-${var.cluster_name}"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id
  tags                        = var.tags

  destinations {
    monitor_account {
      monitor_account_id = azurerm_monitor_workspace.main.id
      name               = "MonitoringAccount"
    }
  }

  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["MonitoringAccount"]
  }

  data_sources {
    prometheus_forwarder {
      name    = "PrometheusDataSource"
      streams = ["Microsoft-PrometheusMetrics"]
      label_include_filter {
        label = "microsoft_metrics_include_label"
        value = "MonitoringData"
      }
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "prometheus_aks" {
  name                    = "dce-prometheus-aks-assoc"
  target_resource_id      = var.aks_cluster_id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.prometheus.id
}

###############################################
# 4. Action Group for Alerts
###############################################
resource "azurerm_monitor_action_group" "aks_alerts" {
  name                = "ag-aks-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  short_name          = "aksalerts"

  email_receiver {
    name          = "AdminEmail"
    email_address = var.alert_email
  }

  tags = var.tags
}

###############################################
# 5. Alert: Pod Issues
###############################################
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "pod_failed" {
  name                 = "alert-aks-pod-issues-${var.cluster_name}"
  resource_group_name  = var.resource_group_name
  location             = var.location
  description          = "Alert when AKS pods are failing (OOMKilled/CrashLoopBackOff/Error)"
  enabled              = true
  scopes               = [azurerm_log_analytics_workspace.main.id]
  severity             = 2
  window_duration      = "PT5M"
  evaluation_frequency = "PT5M"

  criteria {
    query                   = <<-QUERY
      KubePodInventory
      | where ClusterName == "${var.cluster_name}"
      | where ContainerStatus in ("OOMKilled", "Error", "CrashLoopBackOff", "Terminated")
      | summarize PodCount = count() by bin(TimeGenerated, 5m), ContainerStatus, Namespace, Name
      | where PodCount > 0
    QUERY
    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.aks_alerts.id]
    custom_properties = {
      AlertType = "PodFailure"
    }
  }

  tags = var.tags
}

###############################################
# 6. Alert: Node NotReady
###############################################
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "node_not_ready" {
  name                 = "alert-aks-node-notready-${var.cluster_name}"
  resource_group_name  = var.resource_group_name
  location             = var.location
  description          = "Alert when AKS nodes are NotReady"
  enabled              = true
  scopes               = [azurerm_log_analytics_workspace.main.id]
  severity             = 1
  window_duration      = "PT5M"
  evaluation_frequency = "PT5M"

  criteria {
    query                   = <<-QUERY
      KubeNodeInventory
      | where ClusterName == "${var.cluster_name}"
      | where Status != "Ready"
      | summarize NotReadyCount = count() by bin(TimeGenerated, 5m), Computer, Status
      | where NotReadyCount > 0
    QUERY
    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.aks_alerts.id]
    custom_properties = {
      AlertType = "NodeNotReady"
    }
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "node_cpu_high" {
  name                = "alert-aks-node-cpu-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  scopes              = [var.aks_cluster_id]
  description         = "Alert when node CPU utilization exceeds 80%"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace       = "Microsoft.ContainerService/managedClusters"
    metric_name            = "node_cpu_usage_percentage"
    aggregation            = "Average"
    operator               = "GreaterThan"
    threshold              = 80
    skip_metric_validation = true
  }

  action {
    action_group_id = azurerm_monitor_action_group.aks_alerts.id
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "node_memory_high" {
  name                = "alert-aks-node-memory-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  scopes              = [var.aks_cluster_id]
  description         = "Alert when node memory utilization exceeds 80%"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace       = "Microsoft.ContainerService/managedClusters"
    metric_name            = "node_memory_working_set_percentage"
    aggregation            = "Average"
    operator               = "GreaterThan"
    threshold              = 80
    skip_metric_validation = true
  }

  action {
    action_group_id = azurerm_monitor_action_group.aks_alerts.id
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "pod_restart_high" {
  name                = "alert-aks-pod-restart-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  scopes              = [var.aks_cluster_id]
  description         = "Alert when pod restarts exceed threshold"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace       = "Microsoft.ContainerService/managedClusters"
    metric_name            = "node_cpu_usage_millicores"
    aggregation            = "Average"
    operator               = "GreaterThan"
    threshold              = 1000
    skip_metric_validation = true
  }

  action {
    action_group_id = azurerm_monitor_action_group.aks_alerts.id
  }

  tags = var.tags
}

###############################################
# 7. Azure Portal Dashboard
###############################################
resource "azurerm_portal_dashboard" "aks_dashboard" {
  name                = "dashboard-aks-${var.cluster_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags = merge(var.tags, {
    "hidden-title" = "AKS Cluster Health Dashboard - ${var.cluster_name}"
  })

  dashboard_properties = jsonencode({
    lenses = {
      "0" = {
        order = 0
        parts = {
          "0" = {
            position = { x = 0, y = 0, rowSpan = 2, colSpan = 3 }
            metadata = {
              type   = "Extension/HubsExtension/PartType/MarkdownPart"
              inputs = []
              settings = {
                content = {
                  settings = {
                    content = "## AKS Cluster: ${var.cluster_name}\n**Resource Group:** ${var.resource_group_name}\n**Location:** ${var.location}"
                    title   = "Cluster Info"
                  }
                }
              }
            }
          }
          "1" = {
            position = { x = 3, y = 0, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_Azure_Monitoring/PartType/MetricsChartPart"
              inputs = [
                { name = "Scope", value = { resourceIds = [var.aks_cluster_id], mode = 0 } },
                { name = "Version", value = "2.0" },
                { name = "Chart", value = {
                  metrics = [{ resourceMetadata = { id = var.aks_cluster_id }, name = "node_cpu_usage_percentage", aggregationType = 4, namespace = "insights.container/nodes", metricVisualization = { displayName = "Node CPU %" } }]
                  title   = "Node CPU Usage %", titleKind = 1, visualization = { chartType = 2 }
                } }
              ]
            }
          }
          "2" = {
            position = { x = 9, y = 0, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_Azure_Monitoring/PartType/MetricsChartPart"
              inputs = [
                { name = "Scope", value = { resourceIds = [var.aks_cluster_id], mode = 0 } },
                { name = "Version", value = "2.0" },
                { name = "Chart", value = {
                  metrics = [{ resourceMetadata = { id = var.aks_cluster_id }, name = "node_memory_working_set_percentage", aggregationType = 4, namespace = "insights.container/nodes", metricVisualization = { displayName = "Node Memory %" } }]
                  title   = "Node Memory Usage %", titleKind = 1, visualization = { chartType = 2 }
                } }
              ]
            }
          }
          "3" = {
            position = { x = 0, y = 4, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_OperationsManagementSuite_Workspace/PartType/LogsDashboardPart"
              inputs = [
                { name = "ComponentId", value = azurerm_log_analytics_workspace.main.id },
                { name = "Scope", value = { resourceIds = [azurerm_log_analytics_workspace.main.id] } },
                { name = "Version", value = "2.0" },
                { name = "PartTitle", value = "Pod Status" },
                { name = "Query", value = "KubePodInventory | where ClusterName == '${var.cluster_name}' | summarize count() by PodStatus | render piechart" },
                { name = "TimeRange", value = "PT1H" }
              ]
            }
          }
          "4" = {
            position = { x = 6, y = 4, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_OperationsManagementSuite_Workspace/PartType/LogsDashboardPart"
              inputs = [
                { name = "ComponentId", value = azurerm_log_analytics_workspace.main.id },
                { name = "Scope", value = { resourceIds = [azurerm_log_analytics_workspace.main.id] } },
                { name = "Version", value = "2.0" },
                { name = "PartTitle", value = "Node Status" },
                { name = "Query", value = "KubeNodeInventory | where ClusterName == '${var.cluster_name}' | summarize count() by Status | render piechart" },
                { name = "TimeRange", value = "PT1H" }
              ]
            }
          }
          "5" = {
            position = { x = 0, y = 8, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_OperationsManagementSuite_Workspace/PartType/LogsDashboardPart"
              inputs = [
                { name = "ComponentId", value = azurerm_log_analytics_workspace.main.id },
                { name = "Version", value = "2.0" },
                { name = "PartTitle", value = "Container Restarts (Top 10)" },
                { name = "Query", value = "KubePodInventory | where ClusterName == '${var.cluster_name}' | where isnotempty(ContainerRestartCount) | summarize Restarts=sum(ContainerRestartCount) by Name, Namespace | top 10 by Restarts desc | render barchart" },
                { name = "TimeRange", value = "PT1H" }
              ]
            }
          }
          "6" = {
            position = { x = 6, y = 8, rowSpan = 4, colSpan = 6 }
            metadata = {
              type = "Extension/Microsoft_OperationsManagementSuite_Workspace/PartType/LogsDashboardPart"
              inputs = [
                { name = "ComponentId", value = azurerm_log_analytics_workspace.main.id },
                { name = "Version", value = "2.0" },
                { name = "PartTitle", value = "Failed Pods" },
                { name = "Query", value = "KubePodInventory | where ClusterName == '${var.cluster_name}' | where ContainerStatus in ('OOMKilled','Error','CrashLoopBackOff') | summarize count() by bin(TimeGenerated,5m), ContainerStatus | render timechart" },
                { name = "TimeRange", value = "PT1H" }
              ]
            }
          }
        }
      }
    }
    metadata = { model = {} }
  })
}

###############################################
# 8. Azure Monitor Workbook
###############################################
resource "azurerm_application_insights_workbook" "aks_workbook" {
  name                = "00000000-0000-0000-0000-000000000001"
  resource_group_name = var.resource_group_name
  location            = var.location
  display_name        = "AKS Workload Insights - ${var.cluster_name}"
  tags                = var.tags

  data_json = jsonencode({
    version = "Notebook/1.0"
    items = [
      {
        type    = 1
        content = { json = "# AKS Workload Insights\n## Cluster: **${var.cluster_name}**\n\n---" }
        name    = "title"
      },
      {
        type = 9
        content = {
          version = "KqlParameterItem/1.0"
          parameters = [
            {
              name         = "TimeRange"
              type         = 4
              isRequired   = true
              value        = { durationMs = 3600000 }
              typeSettings = { selectableValues = [{ durationMs = 1800000 }, { durationMs = 3600000 }, { durationMs = 14400000 }, { durationMs = 86400000 }] }
              label        = "Time Range"
            },
            {
              name         = "Namespace"
              type         = 2
              isRequired   = false
              multiSelect  = true
              quote        = "'"
              delimiter    = ","
              query        = "KubePodInventory\n| where ClusterName == '${var.cluster_name}'\n| distinct Namespace\n| sort by Namespace asc"
              value        = ["value::all"]
              typeSettings = { additionalResourceOptions = ["value::all"] }
              label        = "Namespace"
            }
          ]
        }
        name = "parameters"
      },
      {
        type    = 1
        content = { json = "## Cluster Overview" }
        name    = "section-overview"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubeNodeInventory\n| where ClusterName == '${var.cluster_name}'\n| summarize TotalNodes = dcount(Computer), ReadyNodes = dcountif(Computer, Status == 'Ready'), NotReadyNodes = dcountif(Computer, Status != 'Ready')\n| extend HealthPercent = round(100.0 * ReadyNodes / TotalNodes, 1)"
          size                     = 3
          title                    = "Node Health Summary"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "tiles"
        }
        name = "node-health-tiles"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubePodInventory\n| where ClusterName == '${var.cluster_name}'\n| where isempty(Namespace) == false\n| summarize TotalPods = dcount(Name), RunningPods = dcountif(Name, PodStatus == 'Running'), PendingPods = dcountif(Name, PodStatus == 'Pending'), FailedPods = dcountif(Name, PodStatus in ('Failed','Unknown'))"
          size                     = 3
          title                    = "Pod Status Summary"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "tiles"
        }
        name = "pod-status-tiles"
      },
      {
        type    = 1
        content = { json = "## Node Metrics" }
        name    = "section-nodes"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubeNodeInventory\n| where ClusterName == '${var.cluster_name}'\n| summarize arg_max(TimeGenerated, *) by Computer\n| extend NodeStatus = iff(Status == 'Ready', 'Ready', 'NotReady')\n| project Computer, NodeStatus, KubeletVersion"
          size                     = 1
          title                    = "Node Status Detail"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "table"
        }
        name = "node-status-table"
      },
      {
        type    = 1
        content = { json = "## Pod & Container Metrics" }
        name    = "section-pods"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubePodInventory\n| where ClusterName == '${var.cluster_name}'\n| summarize arg_max(TimeGenerated, *) by Name, Namespace\n| project Name, Namespace, PodStatus, ContainerStatus, ContainerRestartCount, Node=Computer\n| order by ContainerRestartCount desc"
          size                     = 1
          title                    = "Pod Inventory with Restart Counts"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "table"
        }
        name = "pod-table"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubePodInventory\n| where ClusterName == '${var.cluster_name}'\n| where isnotempty(ContainerRestartCount) and ContainerRestartCount > 0\n| summarize TotalRestarts = sum(ContainerRestartCount) by Name, Namespace\n| top 10 by TotalRestarts desc\n| render barchart"
          size                     = 0
          title                    = "Top 10 Pods by Restart Count"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "barchart"
        }
        name = "restart-chart"
      },
      {
        type    = 1
        content = { json = "## Event & Error Analysis" }
        name    = "section-events"
      },
      {
        type = 3
        content = {
          version                  = "KqlItem/1.0"
          query                    = "KubeEvents\n| where ClusterName == '${var.cluster_name}'\n| where Reason in ('Failed', 'BackOff', 'FailedCreate', 'FailedScheduling', 'OOMKilling', 'Killing')\n| summarize EventCount = count() by Reason, Name, Namespace, bin(TimeGenerated, 5m)\n| order by TimeGenerated desc"
          size                     = 1
          title                    = "Kubernetes Warning Events"
          timeContextFromParameter = "TimeRange"
          queryType                = 0
          resourceType             = "microsoft.operationalinsights/workspaces"
          crossComponentResources  = [azurerm_log_analytics_workspace.main.id]
          visualization            = "table"
        }
        name = "k8s-events-table"
      }
    ]
    styleSettings = {}
    "$schema"     = "https://github.com/Microsoft/Application-Insights-Workbooks/blob/master/schema/workbook.json"
  })
}