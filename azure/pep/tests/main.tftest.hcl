mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  stage               = "dev"
  resource_group_name = "rg-example"
}

run "resource_and_alias_endpoints" {
  command = plan
  variables {
    endpoints = {
      kv = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
        resource_id          = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-example"
        subresource_names    = ["vault"]
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.vaultcore.azure.net"]
      }
      saas = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
        resource_alias       = "sf-pvlinksvc-westus2.e3a1b2c3-0000-0000-0000-000000000000.westus2.azure.privatelinkservice"
        is_manual_connection = true
      }
    }
  }

  assert {
    condition     = azurerm_private_endpoint.default["kv"].name == "ex-dev-wus-kv-pep" && azurerm_private_endpoint.default["kv"].custom_network_interface_name == "ex-dev-wus-kv-pep-nic"
    error_message = "Unexpected names."
  }
  assert {
    condition     = length(azurerm_private_endpoint.default["kv"].private_dns_zone_group) == 1 && length(azurerm_private_endpoint.default["saas"].private_dns_zone_group) == 0
    error_message = "Zone group only for the resource endpoint."
  }
  assert {
    condition     = azurerm_private_endpoint.default["saas"].private_service_connection[0].request_message != null
    error_message = "Manual connection needs a request message."
  }
}

run "alias_requires_manual" {
  command = plan
  variables {
    endpoints = {
      saas = {
        subnet_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
        resource_alias = "svc.e3a1b2c3-0000-0000-0000-000000000000.westus2.azure.privatelinkservice"
      }
    }
  }
  expect_failures = [azurerm_private_endpoint.default["saas"]]
}

run "needs_exactly_one_target" {
  command = plan
  variables {
    endpoints = {
      bad = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
      }
    }
  }
  expect_failures = [azurerm_private_endpoint.default["bad"]]
}
