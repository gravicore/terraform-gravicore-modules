mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

variables {
  az_region           = "westus"
  namespace           = "ex"
  environment         = "data"
  stage               = "dev"
  resource_group_name = "rg-example"
  private_endpoint = {
    subnet_id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/pep"
    private_dns_zone_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.vaultcore.azure.net"
  }
  role_assignments = {
    app = { principal_id = "00000000-0000-0000-0000-000000000003", role_definition_name = "Key Vault Secrets User" }
  }
}

run "private_rbac_defaults" {
  command = plan

  assert {
    condition     = azurerm_key_vault.default[0].name == "ex-data-dev-wus-kv"
    error_message = "Unexpected name."
  }
  assert {
    condition     = azurerm_key_vault.default[0].rbac_authorization_enabled && azurerm_key_vault.default[0].purge_protection_enabled && !azurerm_key_vault.default[0].public_network_access_enabled
    error_message = "RBAC, purge protection on and public access off expected."
  }
  assert {
    condition     = length(module.private_endpoint) == 1 && length(azurerm_role_assignment.deployer) == 0
    error_message = "Private endpoint expected; no deployer roles by default."
  }
}

run "name_too_long" {
  command = plan
  variables {
    application = "platform"
    prefix      = "secrets"
  }
  expect_failures = [azurerm_key_vault.default[0]]
}
