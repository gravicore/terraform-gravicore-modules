# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

resource "azurerm_log_analytics_workspace" "default" {
  count = var.create ? 1 : 0

  name                            = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.prefix, var.name])))
  location                        = local.location
  resource_group_name             = var.resource_group_name
  sku                             = "PerGB2018"
  retention_in_days               = var.retention_in_days
  daily_quota_gb                  = var.daily_quota_gb
  local_authentication_enabled    = var.local_authentication_enabled
  allow_resource_only_permissions = true
  internet_ingestion_access_type  = var.internet_ingestion_access_type
  internet_query_access_type      = var.internet_query_access_type
  tags                            = local.tags
}

resource "azurerm_role_assignment" "default" {
  for_each = var.create ? var.role_assignments : {}

  scope                = azurerm_log_analytics_workspace.default[0].id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type
}

# ----------------------------------------------------------------------------------------------------------------------
# Microsoft Sentinel
# ----------------------------------------------------------------------------------------------------------------------

resource "azurerm_sentinel_log_analytics_workspace_onboarding" "default" {
  count = var.create && var.sentinel_enabled ? 1 : 0

  workspace_id = azurerm_log_analytics_workspace.default[0].id
}
