# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "monitor"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/monitor"
  description = "The owner and name of the Terraform module"
}

variable "az_region" {
  type        = string
  description = "The Azure region to deploy module into (any format the regions module accepts, e.g. `westus` or `West US`)"
}

variable "create" {
  type        = bool
  default     = true
  description = "Set to false to prevent the module from creating any resources"
}

# ----------------------------------------------------------------------------------------------------------------------
# Platform Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

# Recommended

variable "namespace" {
  type        = string
  default     = ""
  description = "Namespace, which could be your organization abbreviation, client name, etc. (e.g. Gravicore 'grv', HashiCorp 'hc')"
}

variable "environment" {
  type        = string
  default     = ""
  description = "The isolated environment the module is associated with (e.g. Shared Services `shared`, Application `app`)"
}

variable "stage" {
  type        = string
  default     = ""
  description = "The development stage (i.e. `dev`, `stg`, `prd`)"
}

variable "application" {
  type        = string
  default     = ""
  description = "The application name (i.e. `apex`, `portal`)"
}

variable "repository" {
  type        = string
  default     = ""
  description = "The repository where the code referencing the module is stored"
}

# Optional

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional map of tags (e.g. business_unit, cost_center)"
}

variable "desc_prefix" {
  type        = string
  default     = "Gravicore:"
  description = "The prefix to add to any descriptions attached to resources"
}

variable "environment_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace` and `environment`"
}

variable "stage_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace`, `environment` and `stage`"
}

variable "module_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace`, `environment`, `stage`, `application`, `region` and `name`"
}

variable "delimiter" {
  type        = string
  default     = "-"
  description = "Delimiter to be used between `namespace`, `environment`, `stage`, `application`, `region` and `name`"
}

locals {
  location           = module.azure_region.location
  location_short     = module.azure_region.location_short
  environment_prefix = var.environment_prefix != "" ? var.environment_prefix : join(var.delimiter, compact([var.namespace, var.environment]))
  stage_prefix       = var.stage_prefix != "" ? var.stage_prefix : join(var.delimiter, compact([local.environment_prefix, var.stage]))
  # Generated names are <name_prefix>-<per-resource prefix>-<name>.
  name_prefix   = join(var.delimiter, compact([local.stage_prefix, var.application, local.location_short]))
  module_prefix = var.module_prefix != "" ? var.module_prefix : join(var.delimiter, compact([local.name_prefix, var.name]))

  business_tags = {
    namespace          = var.namespace
    environment        = var.environment
    environment_prefix = local.environment_prefix
  }
  technical_tags = {
    stage      = var.stage
    module     = var.name
    repository = var.repository
    region     = local.location
  }
  automation_tags = {
    terraform_module = var.terraform_module
    stage_prefix     = local.stage_prefix
    module_prefix    = local.module_prefix
  }
  security_tags = {}

  tags = merge(
    local.business_tags,
    local.technical_tags,
    local.automation_tags,
    local.security_tags,
    var.tags
  )
}

# ----------------------------------------------------------------------------------------------------------------------
# Module Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "Resource group for action groups and alert rules."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part after the name prefix for every rule and action group."
}

variable "action_groups" {
  type = map(object({
    name                   = optional(string)
    short_name             = string
    email_receivers        = optional(map(string), {})
    webhook_receiver_names = optional(list(string), [])
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Action groups keyed by a stable key (for example `sev1`, `sev2`). Alerts refer to them by key.
- `email_receivers`: receiver name to address (a Teams channel email address works for channel posts).
- `webhook_receiver_names`: receiver names whose URIs are in `webhook_receiver_uris` (for example a Teams Workflows "post to channel" trigger; Office 365 connectors are retired).
EOT
}

variable "webhook_receiver_uris" {
  type        = map(string)
  default     = {}
  nullable    = false
  sensitive   = true
  description = "Webhook URIs keyed `<action group key>/<receiver name>`. Sensitive: these URLs carry signatures. Pass them from a secret store, not from code."
}

variable "external_action_group_ids" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Existing action groups, keyed for use in `action_group_keys`."
}

variable "metric_alerts" {
  type = map(object({
    scopes               = list(string)
    description          = optional(string)
    severity             = optional(number, 2)
    frequency            = optional(string, "PT5M")
    window_size          = optional(string, "PT15M")
    auto_mitigate        = optional(bool, true)
    target_resource_type = optional(string)
    criteria = list(object({
      metric_namespace = string
      metric_name      = string
      aggregation      = string
      operator         = string
      threshold        = number
      dimensions       = optional(map(list(string)), {})
    }))
    action_group_keys = list(string)
  }))
  default     = {}
  nullable    = false
  description = "Metric alerts keyed by a short name (for example `psql-cpu`). Set `target_resource_type` for one rule over several resources of a type."
}

variable "log_alerts" {
  type = map(object({
    scopes                  = list(string)
    query                   = string
    display_name            = optional(string)
    description             = optional(string)
    severity                = optional(number, 2)
    evaluation_frequency    = optional(string, "PT5M")
    window_duration         = optional(string, "PT15M")
    time_aggregation_method = optional(string, "Count")
    metric_measure_column   = optional(string)
    operator                = optional(string, "GreaterThan")
    threshold               = optional(number, 0)
    auto_mitigation_enabled = optional(bool, true)
    skip_query_validation   = optional(bool, false)
    action_group_keys       = list(string)
  }))
  default     = {}
  nullable    = false
  description = "Log query alerts keyed by a short name (for example `dag-failed`). Default: fire when the query returns any rows in the last 15 minutes, checked every 5."
}

variable "activity_log_alerts" {
  type = map(object({
    scopes             = list(string)
    category           = string
    description        = optional(string)
    operation_name     = optional(string)
    resource_providers = optional(list(string))
    resource_ids       = optional(list(string))
    levels             = optional(list(string))
    statuses           = optional(list(string))
    service_health = optional(object({
      events    = optional(list(string))
      locations = optional(list(string))
      services  = optional(list(string))
    }))
    resource_health = optional(object({
      current  = optional(list(string))
      previous = optional(list(string))
      reason   = optional(list(string))
    }))
    action_group_keys = list(string)
  }))
  default     = {}
  nullable    = false
  description = "Activity log alerts keyed by a short name. `category` is for example `ServiceHealth`, `ResourceHealth` or `Administrative`. Always created in location `global`."
}
