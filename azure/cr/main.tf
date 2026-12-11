# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  # Never truncated, so two registries can't collide silently. Too long fails the precondition.
  generated_name = lower(replace(join("", compact([local.name_prefix, var.prefix, var.name])), "/[^a-zA-Z0-9]/", ""))
  cr_name        = coalesce(var.name_override, local.generated_name)
}

resource "azurerm_container_registry" "default" {
  count = var.create ? 1 : 0

  name                          = local.cr_name
  location                      = local.location
  resource_group_name           = var.resource_group_name
  sku                           = var.sku
  admin_enabled                 = false
  anonymous_pull_enabled        = false
  public_network_access_enabled = var.public_network_access_enabled
  network_rule_bypass_option    = var.trusted_services_bypass ? "AzureServices" : "None"
  data_endpoint_enabled         = var.data_endpoint_enabled
  retention_policy_in_days      = var.sku == "Premium" ? var.untagged_retention_days : null
  export_policy_enabled         = var.public_network_access_enabled
  tags                          = local.tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{5,50}$", local.cr_name))
      error_message = "Registry name '${local.cr_name}' must be 5 to 50 lowercase letters and digits. Set name, or shorten prefix or the naming context."
    }
    precondition {
      condition     = var.public_network_access_enabled || var.sku == "Premium"
      error_message = "Private-only registries need the Premium SKU."
    }
  }
}

resource "azurerm_role_assignment" "default" {
  for_each = var.create ? var.role_assignments : {}

  scope                = azurerm_container_registry.default[0].id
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
  resource_group_name = var.resource_group_name

  endpoints = {
    (local.cr_name) = {
      name                 = "${local.cr_name}-pep"
      subnet_id            = var.private_endpoint.subnet_id
      resource_id          = azurerm_container_registry.default[0].id
      subresource_names    = ["registry"]
      private_dns_zone_ids = compact([var.private_endpoint.private_dns_zone_id])
    }
  }
}

module "diagnostic" {
  source = "../diagnostic"
  count  = var.create && var.diagnostics != null ? 1 : 0

  target_resource_id         = azurerm_container_registry.default[0].id
  log_analytics_workspace_id = var.diagnostics.log_analytics_workspace_id
}
