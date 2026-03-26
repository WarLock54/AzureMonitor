# ─────────────────────────────────────────
# TASK 2 – Linux Syslog Data Collection Rule
# Collects syslog (daemon, kern, syslog, user)
# equivalent of Windows System/Application logs
# ─────────────────────────────────────────

resource "azurerm_monitor_data_collection_rule" "linux_syslog" {
  name                = "${var.prefix}-dcr-linux-syslog"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = var.tags

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.main.id
      name                  = "law-destination"
    }
  }

  data_flow {
    streams      = ["Microsoft-Syslog", "Microsoft-Perf"]
    destinations = ["law-destination"]
  }

  data_sources {
    syslog {
      name           = "linux-syslog"
      streams        = ["Microsoft-Syslog"]
      facility_names = ["daemon", "kern", "syslog", "user", "auth", "cron"]
      log_levels     = ["Error", "Critical", "Alert", "Emergency", "Warning"]
    }

    # Linux Performance Counters
    performance_counter {
      name                          = "linux-cpu"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers            = ["Processor(*)\\% Processor Time"]
    }

    performance_counter {
      name                          = "linux-mem"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "Memory(*)\\Available MBytes Memory",
        "Memory(*)\\% Used Memory"
      ]
    }

    performance_counter {
      name                          = "linux-disk"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers            = ["Logical Disk(*)\\Free Megabytes"]
    }

    performance_counter {
      name                          = "linux-network"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "Network(*)\\Total Bytes Transmitted",
        "Network(*)\\Total Bytes Received"
      ]
    }
  }
}

# Associate Linux-specific DCR with Linux VM
resource "azurerm_monitor_data_collection_rule_association" "linux_syslog" {
  name                    = "dcr-assoc-linux-syslog"
  target_resource_id      = azurerm_linux_virtual_machine.main.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.linux_syslog.id
}
