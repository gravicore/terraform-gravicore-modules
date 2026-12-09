mock_provider "azurerm" {
  mock_resource "azurerm_monitor_action_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Insights/actionGroups/ag"
    }
  }
}

variables {
  az_region           = "westus"
  namespace           = "ex"
  stage               = "dev"
  resource_group_name = "rg-example"
  action_groups = {
    sev1 = {
      short_name             = "sev1"
      email_receivers        = { oncall = "oncall@example.com" }
      webhook_receiver_names = ["teams"]
    }
  }
  webhook_receiver_uris = { "sev1/teams" = "https://example.invalid/workflows/trigger" }
  metric_alerts = {
    psql-cpu = {
      scopes            = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.DBforPostgreSQL/flexibleServers/pg"]
      criteria          = [{ metric_namespace = "Microsoft.DBforPostgreSQL/flexibleServers", metric_name = "cpu_percent", aggregation = "Average", operator = "GreaterThan", threshold = 80 }]
      action_group_keys = ["sev1"]
    }
  }
  log_alerts = {
    dag-failed = {
      scopes            = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/law"]
      query             = "ContainerAppConsoleLogs | where Log has 'Marking run' and Log has 'failed'"
      action_group_keys = ["sev1"]
    }
  }
  activity_log_alerts = {
    service-health = {
      scopes            = ["/subscriptions/00000000-0000-0000-0000-000000000000"]
      category          = "ServiceHealth"
      service_health    = { locations = ["West US", "Global"] }
      action_group_keys = ["sev1"]
    }
  }
}

run "groups_and_alerts" {
  command = plan

  assert {
    condition     = azurerm_monitor_action_group.default["sev1"].location == "global" && length(azurerm_monitor_action_group.default["sev1"].webhook_receiver) == 1
    error_message = "Global action group with webhook expected."
  }
  assert {
    condition     = azurerm_monitor_activity_log_alert.default["service-health"].location == "global"
    error_message = "Activity log alerts must be global."
  }
  assert {
    condition     = azurerm_monitor_metric_alert.default["psql-cpu"].name == "ex-dev-wus-psql-cpu-ma"
    error_message = "Unexpected metric alert name."
  }
  assert {
    condition     = azurerm_monitor_scheduled_query_rules_alert_v2.default["dag-failed"].location == "West US"
    error_message = "Log alert location expected."
  }
}

run "missing_webhook_uri" {
  command = plan
  variables {
    webhook_receiver_uris = {}
  }
  expect_failures = [azurerm_monitor_action_group.default["sev1"]]
}
