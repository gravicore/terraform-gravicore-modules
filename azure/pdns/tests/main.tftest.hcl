mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  stage               = "dev"
  resource_group_name = "rg-example"
  zones = {
    blob = {
      name                = "privatelink.blob.core.windows.net"
      virtual_network_ids = { spoke = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/spoke", hub = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/hub" }
    }
    app = {
      name                = "example.westus.azurecontainerapps.io"
      virtual_network_ids = { spoke = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/spoke" }
      a_records = {
        wildcard = { name = "*", records = ["10.0.0.10"] }
        apex     = { name = "@", records = ["10.0.0.10"] }
      }
    }
  }
}

run "links_and_records" {
  command = plan

  assert {
    condition     = length(azurerm_private_dns_zone_virtual_network_link.default) == 3
    error_message = "Expected three links."
  }
  assert {
    condition     = azurerm_private_dns_zone_virtual_network_link.default["blob/hub"].name == "ex-dev-wus-hub-pdnslink"
    error_message = "Unexpected link name."
  }
  assert {
    condition     = length(azurerm_private_dns_a_record.default) == 2 && azurerm_private_dns_a_record.default["app/wildcard"].ttl == 300
    error_message = "Expected two A records with default TTL."
  }
}
