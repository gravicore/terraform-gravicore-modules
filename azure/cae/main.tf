# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  cae_name = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.prefix, var.name])))

  # The Consumption profile is always present; its name must be exactly "Consumption".
  workload_profiles = concat(
    [{ name = "Consumption", workload_profile_type = "Consumption", minimum_count = null, maximum_count = null }],
    [for p in var.dedicated_workload_profiles : p],
  )
}

resource "azurerm_container_app_environment" "default" {
  count = var.create ? 1 : 0

  name                               = local.cae_name
  location                           = local.location
  resource_group_name                = var.resource_group_name
  infrastructure_subnet_id           = var.infrastructure_subnet_id
  infrastructure_resource_group_name = var.infrastructure_resource_group_name
  internal_load_balancer_enabled     = var.internal_load_balancer_enabled
  public_network_access              = var.internal_load_balancer_enabled ? "Disabled" : "Enabled"
  zone_redundancy_enabled            = var.zone_redundancy_enabled
  mutual_tls_enabled                 = var.mutual_tls_enabled
  # azure-monitor sends logs through the diagnostic setting below, so Terraform never reads workspace shared keys.
  logs_destination = var.diagnostics == null ? null : "azure-monitor"
  tags             = local.tags

  dynamic "workload_profile" {
    for_each = local.workload_profiles
    content {
      name                  = workload_profile.value.name
      workload_profile_type = workload_profile.value.workload_profile_type
      minimum_count         = workload_profile.value.minimum_count
      maximum_count         = workload_profile.value.maximum_count
    }
  }

  dynamic "identity" {
    for_each = length(var.identity_ids) > 0 ? [1] : []
    content {
      type         = "UserAssigned"
      identity_ids = var.identity_ids
    }
  }

  lifecycle {
    precondition {
      condition     = length(local.cae_name) <= 60
      error_message = "Environment name '${local.cae_name}' must be at most 60 characters."
    }
    precondition {
      condition     = alltrue([for p in var.dedicated_workload_profiles : p.name != "Consumption"])
      error_message = "The Consumption profile is added automatically; don't list it in dedicated_workload_profiles."
    }
  }
}

module "diagnostic" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_container_app_environment.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}

# Internal environments get no public DNS: create a private zone for the default domain with wildcard and apex records.
module "private_dns" {
  source = "../pdns"
  count  = var.create && var.internal_load_balancer_enabled && var.private_dns_zone != null ? 1 : 0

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
  resource_group_name = coalesce(var.private_dns_zone.resource_group_name, var.resource_group_name)

  zones = {
    cae = {
      name                = azurerm_container_app_environment.default[0].default_domain
      virtual_network_ids = var.private_dns_zone.virtual_network_ids
      a_records = {
        wildcard = { name = "*", records = [azurerm_container_app_environment.default[0].static_ip_address] }
        apex     = { name = "@", records = [azurerm_container_app_environment.default[0].static_ip_address] }
      }
    }
  }
}
