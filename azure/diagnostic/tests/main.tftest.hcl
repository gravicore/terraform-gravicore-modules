mock_provider "azurerm" {}

variables {
  target_resource_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.KeyVault/vaults/kv-example"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.OperationalInsights/workspaces/law-example"
}

run "defaults_use_all_logs_group_and_all_metrics" {
  command = plan

  assert {
    condition     = azurerm_monitor_diagnostic_setting.default[0].name == "kv-example-diag"
    error_message = "Default name should be <target>-diag."
  }
  assert {
    condition     = length(data.azurerm_monitor_diagnostic_categories.default) == 0
    error_message = "Category data source should not be read when groups are used."
  }
  assert {
    condition     = one([for l in azurerm_monitor_diagnostic_setting.default[0].enabled_log : l.category_group]) == "allLogs"
    error_message = "Expected the allLogs category group."
  }
  assert {
    condition     = one([for m in azurerm_monitor_diagnostic_setting.default[0].enabled_metric : m.category]) == "AllMetrics"
    error_message = "Expected AllMetrics."
  }
}

run "explicit_categories_override_groups" {
  command = plan
  variables {
    log_categories    = ["AuditEvent"]
    metric_categories = []
  }

  assert {
    condition     = [for l in azurerm_monitor_diagnostic_setting.default[0].enabled_log : l.category] == ["AuditEvent"]
    error_message = "Expected only AuditEvent."
  }
  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.default[0].enabled_metric) == 0
    error_message = "Expected no metrics."
  }
}

run "create_false_creates_nothing" {
  command = plan
  variables {
    create = false
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.default) == 0 && output.diagnostic_setting_id == null
    error_message = "Nothing should be planned."
  }
}

run "needs_a_destination" {
  command = plan
  variables {
    log_analytics_workspace_id = null
  }
  expect_failures = [azurerm_monitor_diagnostic_setting.default]
}
