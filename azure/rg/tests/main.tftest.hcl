mock_provider "azurerm" {}

variables {
  az_region   = "westus"
  namespace   = "ex"
  environment = "data"
  stage       = "dev"
  application = "app"
  resource_groups = {
    core     = {}
    workload = { prefix = "wl", lock_level = "none" }
    custom   = { name = "rg-custom-name", lock_level = null }
  }
}

run "names_and_locks" {
  command = plan

  assert {
    condition     = azurerm_resource_group.default["core"].name == "ex-data-dev-app-wus-rg"
    error_message = "Unexpected generated name: ${azurerm_resource_group.default["core"].name}"
  }
  assert {
    condition     = azurerm_resource_group.default["workload"].name == "ex-data-dev-app-wus-wl-rg"
    error_message = "Unexpected prefixed name."
  }
  assert {
    condition     = azurerm_resource_group.default["custom"].name == "rg-custom-name"
    error_message = "Name override ignored."
  }
  assert {
    condition     = join(",", keys(azurerm_management_lock.default)) == "core,custom"
    error_message = "Null lock_level should fall back to CanNotDelete; none should skip the lock."
  }
  assert {
    condition     = azurerm_resource_group.default["core"].location == "West US"
    error_message = "Location not resolved."
  }
}

run "rejects_bad_lock" {
  command = plan
  variables {
    resource_groups = { x = { lock_level = "Delete" } }
  }
  expect_failures = [var.resource_groups]
}
