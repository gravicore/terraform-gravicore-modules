# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

resource "azurerm_resource_group" "default" {
  for_each = var.create ? var.resource_groups : {}

  name     = coalesce(each.value.name, join(var.delimiter, compact([local.name_prefix, each.value.prefix, var.name])))
  location = local.location
  tags     = merge(local.tags, each.value.tags)
}

resource "azurerm_management_lock" "default" {
  for_each = { for k, rg in azurerm_resource_group.default : k => rg if var.resource_groups[k].lock_level != "none" }

  name       = "${each.value.name}-lock"
  scope      = each.value.id
  lock_level = var.resource_groups[each.key].lock_level
  notes      = "Managed by Terraform. Remove through Terraform, not the portal."
}
