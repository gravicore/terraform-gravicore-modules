# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

resource "azurerm_private_endpoint" "default" {
  for_each = var.create ? var.endpoints : {}

  name                          = coalesce(each.value.name, join(var.delimiter, compact([local.name_prefix, each.key, var.name])))
  custom_network_interface_name = "${coalesce(each.value.name, join(var.delimiter, compact([local.name_prefix, each.key, var.name])))}-nic"
  location                      = local.location
  resource_group_name           = var.resource_group_name
  subnet_id                     = each.value.subnet_id
  tags                          = local.tags

  private_service_connection {
    name                              = join(var.delimiter, compact([local.name_prefix, each.key, "psc"]))
    is_manual_connection              = each.value.is_manual_connection
    private_connection_resource_id    = each.value.resource_id
    private_connection_resource_alias = each.value.resource_alias
    subresource_names                 = each.value.resource_alias == null ? each.value.subresource_names : null
    request_message                   = each.value.is_manual_connection ? each.value.request_message : null
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_ids) > 0 ? [1] : []
    content {
      name                 = "default"
      private_dns_zone_ids = each.value.private_dns_zone_ids
    }
  }

  dynamic "ip_configuration" {
    for_each = each.value.static_ip_configurations
    content {
      name               = ip_configuration.value.name
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = ip_configuration.value.subresource_name
      member_name        = ip_configuration.value.member_name
    }
  }

  lifecycle {
    precondition {
      condition     = (each.value.resource_id == null) != (each.value.resource_alias == null)
      error_message = "Endpoint ${each.key}: set exactly one of resource_id or resource_alias."
    }
    precondition {
      condition     = each.value.resource_alias == null || each.value.is_manual_connection
      error_message = "Endpoint ${each.key}: an alias (Private Link service in another tenant) needs is_manual_connection = true."
    }
  }
}
