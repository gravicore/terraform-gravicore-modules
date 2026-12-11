# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  psql_name  = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.prefix, var.name])))
  is_restore = var.restore != null
}

data "azurerm_client_config" "current" {}

resource "azurerm_postgresql_flexible_server" "default" {
  count = var.create ? 1 : 0

  name                          = local.psql_name
  location                      = local.location
  resource_group_name           = var.resource_group_name
  version                       = local.is_restore ? null : var.postgres_version
  sku_name                      = var.sku_name
  storage_mb                    = var.storage_mb
  auto_grow_enabled             = var.auto_grow_enabled
  backup_retention_days         = var.backup_retention_days
  geo_redundant_backup_enabled  = var.geo_redundant_backup_enabled
  zone                          = var.zone
  delegated_subnet_id           = var.delegated_subnet_id
  private_dns_zone_id           = var.private_dns_zone_id
  public_network_access_enabled = false
  tags                          = local.tags

  # Restore: Azure copies the admin login from the source server.
  create_mode                       = local.is_restore ? "PointInTimeRestore" : "Default"
  source_server_id                  = local.is_restore ? var.restore.source_server_id : null
  point_in_time_restore_time_in_utc = local.is_restore ? var.restore.point_in_time_utc : null

  administrator_login               = local.is_restore || !var.password_auth_enabled ? null : var.administrator_login
  administrator_password_wo         = local.is_restore || !var.password_auth_enabled ? null : var.administrator_password
  administrator_password_wo_version = local.is_restore || !var.password_auth_enabled ? null : var.administrator_password_version

  authentication {
    password_auth_enabled         = var.password_auth_enabled
    active_directory_auth_enabled = var.entra_auth_enabled
    tenant_id                     = var.entra_auth_enabled ? data.azurerm_client_config.current.tenant_id : null
  }

  dynamic "maintenance_window" {
    for_each = var.maintenance_window == null ? [] : [var.maintenance_window]
    content {
      day_of_week  = maintenance_window.value.day_of_week
      start_hour   = maintenance_window.value.start_hour
      start_minute = maintenance_window.value.start_minute
    }
  }

  lifecycle {
    # zone: Azure picks one when none is given and may move it on failover.
    # Restore inputs are create-only (source_server_id and point_in_time_restore_time_in_utc are ForceNew in azurerm 5.x),
    # so removing the restore block later must not replace the server.
    ignore_changes = [zone, create_mode, source_server_id, point_in_time_restore_time_in_utc]

    precondition {
      condition     = can(regex("\\.postgres\\.database\\.azure\\.com$", var.private_dns_zone_id))
      error_message = "private_dns_zone_id must be a zone whose name ends in .postgres.database.azure.com (VNet-integrated servers can't use privatelink.* zones)."
    }
    precondition {
      condition     = local.is_restore || !var.password_auth_enabled || var.administrator_password != null
      error_message = "administrator_password is required when password auth is on (except for a restore)."
    }
    precondition {
      condition     = var.password_auth_enabled || var.entra_auth_enabled
      error_message = "Enable password auth, Entra auth, or both."
    }
  }
}

resource "azurerm_postgresql_flexible_server_active_directory_administrator" "default" {
  for_each = var.create && var.entra_auth_enabled ? var.entra_administrators : {}

  server_name         = azurerm_postgresql_flexible_server.default[0].name
  resource_group_name = var.resource_group_name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  object_id           = each.value.object_id
  principal_name      = each.value.principal_name
  principal_type      = each.value.principal_type
}

resource "azurerm_postgresql_flexible_server_database" "default" {
  for_each = var.create ? var.databases : {}

  name      = coalesce(each.value.name, each.key)
  server_id = azurerm_postgresql_flexible_server.default[0].id
  charset   = each.value.charset
  collation = each.value.collation
}

resource "azurerm_postgresql_flexible_server_configuration" "default" {
  for_each = var.create ? var.server_parameters : {}

  name      = each.key
  server_id = azurerm_postgresql_flexible_server.default[0].id
  value     = each.value
}

module "diagnostic" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_postgresql_flexible_server.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}
