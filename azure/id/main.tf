# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {

  role_assignments = merge([
    for ik, i in var.identities : {
      for rk, r in i.role_assignments : "${ik}/${rk}" => merge(r, { identity_key = ik })
    }
  ]...)

  federated_credentials = merge([
    for ik, i in var.identities : {
      for fk, f in i.federated_identity_credentials : "${ik}/${fk}" => merge(f, { identity_key = ik, key = fk })
    }
  ]...)
}

resource "azurerm_user_assigned_identity" "default" {
  for_each = var.create ? var.identities : {}

  name                = coalesce(each.value.name, join(var.delimiter, compact([local.name_prefix, each.key, var.name])))
  location            = local.location
  resource_group_name = var.resource_group_name
  tags                = local.tags
}

resource "azurerm_role_assignment" "default" {
  for_each = var.create ? local.role_assignments : {}

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  principal_id         = azurerm_user_assigned_identity.default[each.value.identity_key].principal_id
  principal_type       = "ServicePrincipal"
  condition            = each.value.condition
  condition_version    = each.value.condition == null ? null : "2.0"
  description          = each.value.description

  # A new identity can take a while to replicate in Entra ID; skip the lookup that fails during that window.
  skip_service_principal_aad_check = true
}

resource "azurerm_federated_identity_credential" "default" {
  for_each = var.create ? local.federated_credentials : {}

  name                      = each.value.key
  user_assigned_identity_id = azurerm_user_assigned_identity.default[each.value.identity_key].id
  issuer                    = each.value.issuer
  subject                   = each.value.subject
  audience                  = each.value.audience
}
