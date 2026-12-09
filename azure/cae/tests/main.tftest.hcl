mock_provider "azurerm" {}

variables {
  az_region                = "westus"
  namespace                = "ex"
  environment              = "data"
  stage                    = "dev"
  resource_group_name      = "rg-example"
  infrastructure_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/cae"
  diagnostics              = { log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/law" }
  private_dns_zone = {
    virtual_network_ids = { spoke = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v" }
  }
}

run "internal_with_azure_monitor_logs" {
  command = plan

  assert {
    condition     = azurerm_container_app_environment.default[0].name == "ex-data-dev-wus-cae"
    error_message = "Unexpected name."
  }
  assert {
    condition     = azurerm_container_app_environment.default[0].internal_load_balancer_enabled && azurerm_container_app_environment.default[0].public_network_access == "Disabled"
    error_message = "Internal environment expected."
  }
  assert {
    condition     = azurerm_container_app_environment.default[0].logs_destination == "azure-monitor" && azurerm_container_app_environment.default[0].log_analytics_workspace_id == null
    error_message = "Logs should go through azure-monitor, not shared keys."
  }
  assert {
    condition     = output.workload_profile_names == ["Consumption"]
    error_message = "Consumption profile expected."
  }
  assert {
    condition     = length(module.private_dns) == 1
    error_message = "Private zone expected."
  }
}

run "dedicated_profile" {
  command = plan
  variables {
    dedicated_workload_profiles = [{ name = "d4", workload_profile_type = "D4", minimum_count = 0, maximum_count = 1 }]
  }

  assert {
    condition     = output.workload_profile_names == ["Consumption", "d4"]
    error_message = "Dedicated profile missing."
  }
}

run "consumption_not_listed_twice" {
  command = plan
  variables {
    dedicated_workload_profiles = [{ name = "Consumption", workload_profile_type = "Consumption", minimum_count = 0, maximum_count = 1 }]
  }
  expect_failures = [azurerm_container_app_environment.default[0]]
}
