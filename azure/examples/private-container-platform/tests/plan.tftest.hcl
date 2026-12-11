mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

mock_provider "random" {}

run "wiring_plans" {
  command = plan

  assert {
    condition     = length(module.vnet.subnet_ids) == 4
    error_message = "Subnets missing."
  }
}
