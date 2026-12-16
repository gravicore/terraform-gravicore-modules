# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {

  links = merge([
    for zk, z in var.zones : {
      for vk, vnet_id in z.virtual_network_ids : "${zk}/${vk}" => {
        zone_key             = zk
        vnet_key             = vk
        virtual_network_id   = vnet_id
        registration_enabled = z.registration_enabled
        # Azure accepts resolution_policy only on private link zones (`privatelink.*`) and rejects it, even as
        # `Default`, on any other zone (for example a Postgres or Container Apps zone).
        resolution_policy = startswith(z.name, "privatelink.") ? z.resolution_policy : null
      }
    }
  ]...)

  a_records = merge([
    for zk, z in var.zones : {
      for rk, r in z.a_records : "${zk}/${rk}" => merge(r, { zone_key = zk })
    }
  ]...)
}

resource "azurerm_private_dns_zone" "default" {
  for_each = var.create ? var.zones : {}

  name                = each.value.name
  resource_group_name = var.resource_group_name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "default" {
  for_each = var.create ? local.links : {}

  name                 = join(var.delimiter, compact([local.name_prefix, each.value.vnet_key, "pdnslink"]))
  private_dns_zone_id  = azurerm_private_dns_zone.default[each.value.zone_key].id
  virtual_network_id   = each.value.virtual_network_id
  registration_enabled = each.value.registration_enabled
  resolution_policy    = each.value.resolution_policy
  tags                 = local.tags
}

resource "azurerm_private_dns_a_record" "default" {
  for_each = var.create ? local.a_records : {}

  name                = each.value.name
  private_dns_zone_id = azurerm_private_dns_zone.default[each.value.zone_key].id
  ttl                 = each.value.ttl
  records             = each.value.records
  tags                = local.tags
}
