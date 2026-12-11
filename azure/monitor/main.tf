# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {

  alert_prefix = join(var.delimiter, compact([local.name_prefix, var.prefix]))

  action_group_ids = merge(
    var.external_action_group_ids,
    { for k, v in azurerm_monitor_action_group.default : k => v.id },
  )
}

# ----------------------------------------------------------------------------------------------------------------------
# Action groups
# ----------------------------------------------------------------------------------------------------------------------

resource "azurerm_monitor_action_group" "default" {
  for_each = var.create ? var.action_groups : {}

  name                = coalesce(each.value.name, join(var.delimiter, [local.alert_prefix, each.key, "ag"]))
  short_name          = each.value.short_name
  resource_group_name = var.resource_group_name
  location            = "global"
  tags                = local.tags

  dynamic "email_receiver" {
    for_each = each.value.email_receivers
    content {
      name                    = email_receiver.key
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }

  # Webhook URLs (for example a Teams Workflows trigger URL) carry a signature, so they come from a sensitive variable.
  dynamic "webhook_receiver" {
    for_each = toset(each.value.webhook_receiver_names)
    content {
      name                    = webhook_receiver.value
      service_uri             = var.webhook_receiver_uris["${each.key}/${webhook_receiver.value}"]
      use_common_alert_schema = true
    }
  }

  lifecycle {
    precondition {
      condition     = length(each.value.short_name) <= 12
      error_message = "Action group short_name '${each.value.short_name}' must be at most 12 characters."
    }
    precondition {
      condition     = alltrue([for n in each.value.webhook_receiver_names : contains(nonsensitive(keys(var.webhook_receiver_uris)), "${each.key}/${n}")])
      error_message = "Every webhook receiver of action group ${each.key} needs a URI in webhook_receiver_uris[\"${each.key}/<name>\"]."
    }
  }
}

# ----------------------------------------------------------------------------------------------------------------------
# Metric alerts
# ----------------------------------------------------------------------------------------------------------------------

resource "azurerm_monitor_metric_alert" "default" {
  for_each = var.create ? var.metric_alerts : {}

  name                     = join(var.delimiter, [local.alert_prefix, each.key, "ma"])
  resource_group_name      = var.resource_group_name
  scopes                   = each.value.scopes
  description              = each.value.description
  severity                 = each.value.severity
  frequency                = each.value.frequency
  window_size              = each.value.window_size
  auto_mitigate            = each.value.auto_mitigate
  target_resource_type     = each.value.target_resource_type
  target_resource_location = each.value.target_resource_type == null ? null : local.location
  tags                     = local.tags

  dynamic "criteria" {
    for_each = each.value.criteria
    content {
      metric_namespace = criteria.value.metric_namespace
      metric_name      = criteria.value.metric_name
      aggregation      = criteria.value.aggregation
      operator         = criteria.value.operator
      threshold        = criteria.value.threshold

      dynamic "dimension" {
        for_each = criteria.value.dimensions
        content {
          name     = dimension.key
          operator = "Include"
          values   = dimension.value
        }
      }
    }
  }

  dynamic "action" {
    for_each = toset(each.value.action_group_keys)
    content {
      action_group_id = local.action_group_ids[action.value]
    }
  }
}

# ----------------------------------------------------------------------------------------------------------------------
# Log query alerts
# ----------------------------------------------------------------------------------------------------------------------

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "default" {
  for_each = var.create ? var.log_alerts : {}

  name                    = join(var.delimiter, [local.alert_prefix, each.key, "la"])
  display_name            = each.value.display_name
  resource_group_name     = var.resource_group_name
  location                = local.location
  scopes                  = each.value.scopes
  description             = each.value.description
  severity                = each.value.severity
  evaluation_frequency    = each.value.evaluation_frequency
  window_duration         = each.value.window_duration
  auto_mitigation_enabled = each.value.auto_mitigation_enabled
  skip_query_validation   = each.value.skip_query_validation
  tags                    = local.tags

  criteria {
    query                   = each.value.query
    time_aggregation_method = each.value.time_aggregation_method
    metric_measure_column   = each.value.metric_measure_column
    operator                = each.value.operator
    threshold               = each.value.threshold

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [for k in each.value.action_group_keys : local.action_group_ids[k]]
  }
}

# ----------------------------------------------------------------------------------------------------------------------
# Activity log alerts (service health, resource health, administrative operations)
# ----------------------------------------------------------------------------------------------------------------------

resource "azurerm_monitor_activity_log_alert" "default" {
  for_each = var.create ? var.activity_log_alerts : {}

  name                = join(var.delimiter, [local.alert_prefix, each.key, "ala"])
  resource_group_name = var.resource_group_name
  location            = "global"
  scopes              = each.value.scopes
  description         = each.value.description
  tags                = local.tags

  criteria {
    category           = each.value.category
    operation_name     = each.value.operation_name
    resource_providers = each.value.resource_providers
    resource_ids       = each.value.resource_ids
    levels             = each.value.levels
    statuses           = each.value.statuses

    dynamic "service_health" {
      for_each = each.value.service_health == null ? [] : [each.value.service_health]
      content {
        events    = service_health.value.events
        locations = service_health.value.locations
        services  = service_health.value.services
      }
    }

    dynamic "resource_health" {
      for_each = each.value.resource_health == null ? [] : [each.value.resource_health]
      content {
        current  = resource_health.value.current
        previous = resource_health.value.previous
        reason   = resource_health.value.reason
      }
    }
  }

  dynamic "action" {
    for_each = toset(each.value.action_group_keys)
    content {
      action_group_id = local.action_group_ids[action.value]
    }
  }
}
