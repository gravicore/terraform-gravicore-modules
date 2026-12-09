# ----------------------------------------------------------------------------------------------------------------------
# Diagnostic setting
# ----------------------------------------------------------------------------------------------------------------------

# Only read when the caller asks for every individual log category instead of category groups.
data "azurerm_monitor_diagnostic_categories" "default" {
  count       = var.create && local.use_all_log_categories ? 1 : 0
  resource_id = var.target_resource_id
}

resource "azurerm_monitor_diagnostic_setting" "default" {
  count = var.create ? 1 : 0

  name               = local.name
  target_resource_id = var.target_resource_id

  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = var.log_analytics_workspace_id == null ? null : var.log_analytics_destination_type
  storage_account_id             = var.storage_account_id

  dynamic "enabled_log" {
    for_each = local.log_category_groups
    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = local.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.metric_categories
    content {
      category = enabled_metric.value
    }
  }

  lifecycle {
    # Some resource types ignore the requested destination type, which would show as drift on every plan.
    ignore_changes = [log_analytics_destination_type]

    precondition {
      condition     = var.log_analytics_workspace_id != null || var.storage_account_id != null
      error_message = "Set log_analytics_workspace_id, storage_account_id, or both."
    }
  }
}

locals {
  name = coalesce(var.setting_name, join("-", [element(split("/", var.target_resource_id), length(split("/", var.target_resource_id)) - 1), "diag"]))

  use_all_log_categories = var.log_categories == null && length(var.log_category_groups) == 0

  log_category_groups = var.log_categories == null ? var.log_category_groups : []

  log_categories = (
    var.log_categories != null ? var.log_categories :
    local.use_all_log_categories ? [
      for c in try(data.azurerm_monitor_diagnostic_categories.default[0].log_category_types, []) : c
      if !contains(var.excluded_log_categories, c)
    ] : []
  )
}
