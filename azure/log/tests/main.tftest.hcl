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
  assert {
    condition     = length(azurerm_sentinel_log_analytics_workspace_onboarding.default) == 0
    error_message = "Sentinel should be off by default."
  }
}

run "sentinel_enabled" {
  command = plan
  variables {
    sentinel_enabled = true
  }

  assert {
    condition     = length(azurerm_sentinel_log_analytics_workspace_onboarding.default) == 1
    error_message = "Sentinel onboarding should be created when enabled."
  }
}

run "sentinel_respects_create" {
  command = plan
  variables {
    create           = false
    sentinel_enabled = true
  }

  assert {
    condition     = length(azurerm_sentinel_log_analytics_workspace_onboarding.default) == 0
    error_message = "Nothing should be created when create is false."
  }
}

run "retention_bounds" {
  command = plan
  variables {
    retention_in_days = 7
  }
  expect_failures = [var.retention_in_days]
}
