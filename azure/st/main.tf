# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  # Never truncated: cutting to 24 drops the prefix first and lets two accounts collide. Too long fails the precondition.
  generated_name = lower(replace(join("", compact([local.name_prefix, var.prefix, var.name])), "/[^a-zA-Z0-9]/", ""))
  st_name        = coalesce(var.name_override, local.generated_name)
}

resource "azurerm_storage_account" "default" {
  count = var.create ? 1 : 0

  name                              = local.st_name
  location                          = local.location
  resource_group_name               = var.resource_group_name
  account_kind                      = "StorageV2"
  account_tier                      = var.account_tier
  account_replication_type          = var.account_replication_type
  access_tier                       = var.access_tier
  is_hns_enabled                    = var.is_hns_enabled
  public_network_access             = var.public_network_access
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = true
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled
  tags                              = local.tags

  blob_properties {
    versioning_enabled = var.is_hns_enabled ? false : var.blob_versioning_enabled

    delete_retention_policy {
      days = var.blob_soft_delete_days
    }

    container_delete_retention_policy {
      days = var.container_soft_delete_days
    }
  }

  network_rules {
    default_action             = "Deny"
    bypass                     = var.network_bypass
    ip_rules                   = var.allowed_ip_rules
    virtual_network_subnet_ids = var.allowed_subnet_ids

    dynamic "private_link_access" {
      for_each = var.resource_access_rules
      content {
        endpoint_resource_id = private_link_access.value.resource_id
        endpoint_tenant_id   = private_link_access.value.tenant_id
      }
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", local.st_name))
      error_message = "Storage account name '${local.st_name}' must be 3 to 24 lowercase letters and digits. Set name, or shorten prefix or the naming context."
    }
  }
}

# Containers go through ARM (storage_account_id), so plan and apply never touch the blob data plane.
resource "azurerm_storage_container" "default" {
  for_each = var.create ? var.containers : {}

  name                  = coalesce(each.value.name, each.key)
  storage_account_id    = azurerm_storage_account.default[0].id
  container_access_type = "private"
  metadata              = each.value.metadata
}

resource "azurerm_storage_management_policy" "default" {
  count = var.create && length(var.management_policy_rules) > 0 ? 1 : 0

  storage_account_id = azurerm_storage_account.default[0].id

  dynamic "rule" {
    for_each = var.management_policy_rules
    content {
      name    = rule.key
      enabled = rule.value.enabled

      filters {
        blob_types   = rule.value.blob_types
        prefix_match = rule.value.prefix_match
      }

      actions {
        base_blob {
          delete_after_days_since_creation_greater_than       = rule.value.delete_after_days_since_creation
          delete_after_days_since_modification_greater_than   = rule.value.delete_after_days_since_modification
          tier_to_cool_after_days_since_creation_greater_than = rule.value.tier_to_cool_after_days_since_creation
        }

        dynamic "snapshot" {
          for_each = rule.value.delete_snapshots_after_days == null ? [] : [1]
          content {
            delete_after_days_since_creation_greater_than = rule.value.delete_snapshots_after_days
          }
        }

        dynamic "version" {
          for_each = rule.value.delete_versions_after_days == null ? [] : [1]
          content {
            delete_after_days_since_creation = rule.value.delete_versions_after_days
          }
        }
      }
    }
  }

  depends_on = [azurerm_storage_container.default]
}

resource "azurerm_role_assignment" "default" {
  for_each = var.create ? var.role_assignments : {}

  scope                = each.value.container_key == null ? azurerm_storage_account.default[0].id : azurerm_storage_container.default[each.value.container_key].id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type
}

module "private_endpoint" {
  source = "../pep"
  count  = var.create && length(var.private_endpoints) > 0 ? 1 : 0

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
  resource_group_name = var.resource_group_name

  endpoints = {
    for sub, pe in var.private_endpoints : "${local.st_name}-${sub}" => {
      name                 = "${local.st_name}-${sub}-pep"
      subnet_id            = pe.subnet_id
      resource_id          = azurerm_storage_account.default[0].id
      subresource_names    = [sub]
      private_dns_zone_ids = compact([pe.private_dns_zone_id])
    }
  }
}

# Account level: metrics only (the account has no log categories).
module "diagnostic_account" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_storage_account.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
  log_category_groups        = []
  log_categories             = []
}

# Blob service: read, write and delete logs plus metrics.
module "diagnostic_blob" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = "${azurerm_storage_account.default[0].id}/blobServices/default"
  setting_name               = "${local.st_name}-blob-diag"
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}
