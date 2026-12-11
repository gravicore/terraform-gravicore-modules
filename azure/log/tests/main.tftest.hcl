mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  stage               = "dev"
  resource_group_name = "rg-example"
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_log_analytics_workspace.default[0].name == "ex-dev-wus-log"
    error_message = "Unexpected name."
  }
  assert {
    condition     = azurerm_log_analytics_workspace.default[0].local_authentication_enabled == false
    error_message = "Local auth should be off by default."
  }
}

run "retention_bounds" {
  command = plan
  variables {
    retention_in_days = 7
  }
  expect_failures = [var.retention_in_days]
}
