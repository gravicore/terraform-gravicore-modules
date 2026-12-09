mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  environment         = "data"
  stage               = "prd"
  resource_group_name = "rg-example"
}

run "creates_static_ip" {
  command = plan

  assert {
    condition     = azurerm_nat_gateway.default[0].name == "ex-data-prd-wus-nat"
    error_message = "Unexpected NAT name."
  }
  assert {
    condition     = azurerm_public_ip.default[0].allocation_method == "Static" && azurerm_public_ip.default[0].sku == "Standard"
    error_message = "IP must be Standard static."
  }
}

run "bring_your_own_ip" {
  command = plan
  variables {
    existing_public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core/providers/Microsoft.Network/publicIPAddresses/pip-example"
  }

  assert {
    condition     = length(azurerm_public_ip.default) == 0 && output.public_ip_id == var.existing_public_ip_id
    error_message = "Existing IP should be used."
  }
}
