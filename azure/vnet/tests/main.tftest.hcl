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
      nsg              = {}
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
