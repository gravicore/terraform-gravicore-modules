locals {
  module_name = "nat"
  nat_name    = coalesce(var.name, join(var.delimiter, compact([local.name_prefix, var.prefix, "nat"])))
  create_pip  = var.create && var.existing_public_ip_id == null
}

resource "azurerm_public_ip" "default" {
  count = local.create_pip ? 1 : 0

  name                = join(var.delimiter, [local.nat_name, "pip"])
  location            = local.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  tags                = local.tags
}

resource "azurerm_nat_gateway" "default" {
  count = var.create ? 1 : 0

  name                    = local.nat_name
  location                = local.location
  resource_group_name     = var.resource_group_name
  sku_name                = "Standard"
  idle_timeout_in_minutes = var.idle_timeout_in_minutes
  zones                   = var.zones
  tags                    = local.tags
}

resource "azurerm_nat_gateway_public_ip_association" "default" {
  count = var.create ? 1 : 0

  nat_gateway_id       = azurerm_nat_gateway.default[0].id
  public_ip_address_id = local.create_pip ? azurerm_public_ip.default[0].id : var.existing_public_ip_id
}

module "diagnostic" {
  source = "../diagnostic"
  count  = local.create_pip && var.log_analytics_workspace_id != null ? 1 : 0

  target_resource_id         = azurerm_public_ip.default[0].id
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
