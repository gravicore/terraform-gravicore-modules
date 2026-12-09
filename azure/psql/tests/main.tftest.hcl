mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
    }
  }
}

variables {
  az_region              = "westus"
  namespace              = "ex"
  environment            = "data"
  stage                  = "dev"
  resource_group_name    = "rg-example"
  delegated_subnet_id    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/v/subnets/psql"
  private_dns_zone_id    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/example.postgres.database.azure.com"
  administrator_password = "not-a-real-password-1"
  databases              = { app = {} }
}

run "private_write_only_password" {
  command = plan

  assert {
    condition     = azurerm_postgresql_flexible_server.default[0].name == "ex-data-dev-wus-psql"
    error_message = "Unexpected name."
  }
  assert {
    condition     = azurerm_postgresql_flexible_server.default[0].public_network_access_enabled == false
    error_message = "Public access should be off."
  }
  assert {
    condition     = azurerm_postgresql_flexible_server.default[0].administrator_password == null
    error_message = "The password must only be sent write-only."
  }
  assert {
    condition     = azurerm_postgresql_flexible_server.default[0].create_mode == "Default"
    error_message = "Default create mode expected."
  }
}

run "restore_omits_admin" {
  command = plan
  variables {
    name                   = "ex-data-dev-wus-psql-restored"
    administrator_password = null
    restore = {
      source_server_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.DBforPostgreSQL/flexibleServers/old"
      point_in_time_utc = "2027-01-05T10:00:00Z"
    }
  }

  assert {
    condition     = azurerm_postgresql_flexible_server.default[0].create_mode == "PointInTimeRestore" && azurerm_postgresql_flexible_server.default[0].administrator_password_wo_version == null
    error_message = "Restore should not set an admin login."
  }
}

run "rejects_privatelink_zone" {
  command = plan
  variables {
    private_dns_zone_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.postgres.database.azure.com.example"
  }
  expect_failures = [azurerm_postgresql_flexible_server.default[0]]
}

run "password_required" {
  command = plan
  variables {
    administrator_password = null
  }
  expect_failures = [azurerm_postgresql_flexible_server.default[0]]
}
