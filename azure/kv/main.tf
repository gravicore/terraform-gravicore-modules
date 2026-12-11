# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  kv_name = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.prefix, var.name])))
}

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "default" {
  count = var.create ? 1 : 0

  name                          = local.kv_name
  location                      = local.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = var.sku_name
  rbac_authorization_enabled    = true
  purge_protection_enabled      = var.purge_protection_enabled
  soft_delete_retention_days    = var.soft_delete_retention_days
  public_network_access_enabled = var.public_network_access_enabled
  tags                          = local.tags

  network_acls {
    default_action             = "Deny"
    bypass                     = var.trusted_services_bypass ? "AzureServices" : "None"
    ip_rules                   = var.allowed_ip_rules
    virtual_network_subnet_ids = []
  }

  lifecycle {
    precondition {
      condition     = length(local.kv_name) >= 3 && length(local.kv_name) <= 24
      error_message = "Key Vault name '${local.kv_name}' must be 3 to 24 characters. Shorten the prefix or set name."
    }
  }
}

resource "azurerm_role_assignment" "deployer" {
  for_each = var.create ? toset(var.deployer_role_names) : toset([])

  scope                = azurerm_key_vault.default[0].id
  role_definition_name = each.value
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "default" {
  for_each = var.create ? var.role_assignments : {}

  scope                = azurerm_key_vault.default[0].id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type
}

module "private_endpoint" {
  source = "../pep"
  count  = var.create && var.private_endpoint != null ? 1 : 0

  az_region           = var.az_region
  namespace           = var.namespace
  environment         = var.environment
  stage               = var.stage
  application         = var.application
  repository          = var.repository
  tags                = var.tags
  environment_prefix  = var.environment_prefix
  stage_prefix        = var.stage_prefix
  delimiter           = var.delimiter
  resource_group_name = coalesce(var.private_endpoint.resource_group_name, var.resource_group_name)

  endpoints = {
    (local.kv_name) = {
      name                 = "${local.kv_name}-pep"
      subnet_id            = var.private_endpoint.subnet_id
      resource_id          = azurerm_key_vault.default[0].id
      subresource_names    = ["vault"]
      private_dns_zone_ids = compact([var.private_endpoint.private_dns_zone_id])
    }
  }
}

module "diagnostic" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_key_vault.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}
