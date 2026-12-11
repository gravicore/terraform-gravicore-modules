# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  vnet_name   = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.prefix, var.name])))
  nsg_subnets = { for k, s in var.subnets : k => s if s.nsg != null }
}

resource "azurerm_virtual_network" "default" {
  count = var.create ? 1 : 0

  name                = local.vnet_name
  location            = local.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space
  dns_servers         = var.dns_servers
  tags                = local.tags
}

resource "azurerm_subnet" "default" {
  for_each = var.create ? var.subnets : {}

  name                                          = coalesce(each.value.name, join(var.delimiter, [local.vnet_name, each.key, "snet"]))
  resource_group_name                           = var.resource_group_name
  virtual_network_name                          = azurerm_virtual_network.default[0].name
  address_prefixes                              = each.value.address_prefixes
  default_outbound_access_enabled               = each.value.default_outbound_access_enabled
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = each.value.private_link_service_network_policies_enabled

  dynamic "service_endpoint" {
    for_each = toset(each.value.service_endpoints)
    content {
      service = service_endpoint.value
    }
  }

  dynamic "delegation" {
    for_each = each.value.delegation == null ? [] : [each.value.delegation]
    content {
      name = coalesce(delegation.value.name, replace(delegation.value.service, "/", "."))
      service_delegation {
        name    = delegation.value.service
        actions = delegation.value.actions
      }
    }
  }
}

resource "azurerm_network_security_group" "default" {
  for_each = var.create ? local.nsg_subnets : {}

  name                = join(var.delimiter, [azurerm_subnet.default[each.key].name, "nsg"])
  location            = local.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  dynamic "security_rule" {
    for_each = each.value.nsg.rules
    content {
      name              = security_rule.value.name
      priority          = security_rule.value.priority
      direction         = security_rule.value.direction
      access            = security_rule.value.access
      protocol          = security_rule.value.protocol
      source_port_range = "*"
      description       = security_rule.value.description

      # Azure accepts service tags and "*" only in the singular fields, and several values only in the plural ones,
      # so one value goes to *_prefix / *_range and two or more go to *_prefixes / *_ranges.
      destination_port_range       = length(security_rule.value.destination_port_ranges) == 1 ? security_rule.value.destination_port_ranges[0] : null
      destination_port_ranges      = length(security_rule.value.destination_port_ranges) > 1 ? security_rule.value.destination_port_ranges : null
      source_address_prefix        = length(security_rule.value.source_address_prefixes) == 1 ? security_rule.value.source_address_prefixes[0] : null
      source_address_prefixes      = length(security_rule.value.source_address_prefixes) > 1 ? security_rule.value.source_address_prefixes : null
      destination_address_prefix   = length(security_rule.value.destination_address_prefixes) == 1 ? security_rule.value.destination_address_prefixes[0] : null
      destination_address_prefixes = length(security_rule.value.destination_address_prefixes) > 1 ? security_rule.value.destination_address_prefixes : null
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "default" {
  for_each = azurerm_network_security_group.default

  subnet_id                 = azurerm_subnet.default[each.key].id
  network_security_group_id = each.value.id
}

resource "azurerm_subnet_nat_gateway_association" "default" {
  # Keyed on the subnet keys only, so a NAT gateway created in the same apply works.
  for_each = var.create ? toset(var.nat_gateway_subnet_keys) : toset([])

  subnet_id      = azurerm_subnet.default[each.value].id
  nat_gateway_id = var.nat_gateway_id

  lifecycle {
    precondition {
      condition     = var.nat_gateway_id != null
      error_message = "nat_gateway_id is required when nat_gateway_subnet_keys is set."
    }
  }
}

# Local side of each peering only. The remote side needs a provider for the remote subscription and is left to the caller.
resource "azurerm_virtual_network_peering" "default" {
  for_each = var.create ? var.peerings : {}

  name                         = coalesce(each.value.name, join(var.delimiter, [local.vnet_name, "to", each.key]))
  resource_group_name          = var.resource_group_name
  virtual_network_name         = azurerm_virtual_network.default[0].name
  remote_virtual_network_id    = each.value.remote_virtual_network_id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic
  use_remote_gateways          = each.value.use_remote_gateways
}

module "diagnostic" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_virtual_network.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}
