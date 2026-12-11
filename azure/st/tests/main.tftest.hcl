mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  environment         = "data"
  stage               = "dev"
  resource_group_name = "rg-example"
  is_hns_enabled      = true
  containers = {
    raw       = {}
    task-logs = {}
  }
  management_policy_rules = {
    raw-30d = { prefix_match = ["raw/"], delete_after_days_since_creation = 30 }
  }
  private_endpoints = {
    blob = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep" }
    dfs  = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep" }
  }
  diagnostics = { log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/law" }
}

run "adls_private_defaults" {
  command = plan

  assert {
    condition     = azurerm_storage_account.default[0].name == "exdatadevwusst"
    error_message = "Unexpected name: ${azurerm_storage_account.default[0].name}"
  }
  assert {
    condition     = azurerm_storage_account.default[0].public_network_access == "Disabled" && !azurerm_storage_account.default[0].shared_access_key_enabled
    error_message = "Public access and shared keys should be off."
  }
  assert {
    condition     = azurerm_storage_container.default["task-logs"].name == "task-logs"
    error_message = "Container name should default to the key."
  }
  assert {
    condition     = azurerm_storage_management_policy.default[0].rule[0].actions[0].base_blob[0].delete_after_days_since_creation_greater_than == 30
    error_message = "Lifecycle rule missing."
  }
  assert {
    condition     = length(module.private_endpoint) == 1 && length(module.diagnostic_blob) == 1
    error_message = "Endpoints and blob diagnostics expected."
  }
}

run "bad_name" {
  command = plan
  variables {
    name_override = "Not-Valid"
  }
  expect_failures = [azurerm_storage_account.default[0]]
}

run "long_generated_name_fails_instead_of_truncating" {
  command = plan
  variables {
    application = "payments"
    prefix      = "logs"
  }
  expect_failures = [azurerm_storage_account.default[0]]
}
