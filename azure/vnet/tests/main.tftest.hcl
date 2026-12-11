mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  environment         = "data"
  stage               = "dev"
  resource_group_name = "rg-example"
  address_space       = ["10.10.0.0/22"]
  subnets = {
    cae = {
      address_prefixes = ["10.10.0.0/23"]
      delegation       = { service = "Microsoft.App/environments" }
      nsg = {
        rules = [
          {
            name                    = "allow-https-from-vnet"
            priority                = 100
            direction               = "Inbound"
            access                  = "Allow"
            protocol                = "Tcp"
            destination_port_ranges = ["443"]
            source_address_prefixes = ["VirtualNetwork"]
          },
          {
            name                    = "allow-from-two-ranges"
            priority                = 110
            direction               = "Inbound"
            access                  = "Allow"
            protocol                = "Tcp"
            destination_port_ranges = ["80", "8080-8081"]
            source_address_prefixes = ["10.1.0.0/16", "10.2.0.0/16"]
          },
        ]
      }
    }
    psql = {
      address_prefixes  = ["10.10.2.0/28"]
      delegation        = { service = "Microsoft.DBforPostgreSQL/flexibleServers" }
      service_endpoints = ["Microsoft.Storage"]
    }
    pep = { address_prefixes = ["10.10.2.64/27"] }
  }
  nat_gateway_id          = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.Network/natGateways/nat-example"
  nat_gateway_subnet_keys = ["cae"]
  diagnostics             = { log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.OperationalInsights/workspaces/law-example" }
}

run "subnets_nsg_nat" {
  command = plan

  assert {
    condition     = azurerm_virtual_network.default[0].name == "ex-data-dev-wus-vnet"
    error_message = "Unexpected VNet name."
  }
  assert {
    condition     = azurerm_subnet.default["cae"].name == "ex-data-dev-wus-vnet-cae-snet"
    error_message = "Unexpected subnet name."
  }
  assert {
    condition     = azurerm_subnet.default["cae"].delegation[0].service_delegation[0].name == "Microsoft.App/environments"
    error_message = "Delegation missing."
  }
  assert {
    condition     = azurerm_subnet.default["pep"].default_outbound_access_enabled == false
    error_message = "Default outbound should be off."
  }
  assert {
    condition     = length(azurerm_subnet.default["psql"].service_endpoint) == 1
    error_message = "Service endpoint block missing."
  }
  assert {
    condition     = join(",", keys(azurerm_network_security_group.default)) == "cae"
    error_message = "Only cae should get an NSG."
  }
  assert {
    condition     = join(",", keys(azurerm_subnet_nat_gateway_association.default)) == "cae"
    error_message = "Only cae should use the NAT gateway."
  }
  assert {
    condition     = length(module.diagnostic) == 1
    error_message = "Diagnostics expected."
  }
}

run "nsg_single_vs_plural_fields" {
  command = plan

  assert {
    condition = anytrue([
      for r in azurerm_network_security_group.default["cae"].security_rule :
      r.name == "allow-https-from-vnet" && r.source_address_prefix == "VirtualNetwork" && r.destination_address_prefix == "*" && r.destination_port_range == "443" && try(length(r.source_address_prefixes), 0) == 0
    ])
    error_message = "A single service tag, the default '*' and a single port must use the singular fields."
  }
  assert {
    condition = anytrue([
      for r in azurerm_network_security_group.default["cae"].security_rule :
      r.name == "allow-from-two-ranges" && try(length(r.source_address_prefixes), 0) == 2 && try(length(r.destination_port_ranges), 0) == 2 && r.source_address_prefix == null
    ])
    error_message = "Two or more values must use the plural fields."
  }
}

run "rejects_tag_in_list" {
  command = plan
  variables {
    subnets = {
      app = {
        address_prefixes = ["10.10.0.0/24"]
        nsg = {
          rules = [{
            name                    = "bad"
            priority                = 100
            direction               = "Inbound"
            access                  = "Allow"
            protocol                = "Tcp"
            destination_port_ranges = ["443"]
            source_address_prefixes = ["VirtualNetwork", "10.1.0.0/16"]
          }]
        }
      }
    }
    nat_gateway_subnet_keys = []
  }
  expect_failures = [var.subnets]
}
