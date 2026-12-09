mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  environment         = "data"
  stage               = "dev"
  resource_group_name = "rg-example"
  private_endpoint = {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
  }
}

run "private_premium_defaults" {
  command = plan

  assert {
    condition     = azurerm_container_registry.default[0].name == "exdatadevwuscr"
    error_message = "Unexpected name."
  }
  assert {
    condition     = !azurerm_container_registry.default[0].admin_enabled && !azurerm_container_registry.default[0].public_network_access_enabled
    error_message = "Admin user and public access should be off."
  }
  assert {
    condition     = azurerm_container_registry.default[0].network_rule_bypass_option == "AzureServices"
    error_message = "Trusted services bypass expected."
  }
}

run "private_needs_premium" {
  command = plan
  variables {
    sku = "Standard"
  }
  expect_failures = [azurerm_container_registry.default[0]]
}
