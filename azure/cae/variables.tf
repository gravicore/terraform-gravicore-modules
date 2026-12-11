# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "cae"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/cae"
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
  description = "Resource group for the environment."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full environment name. Overrides the generated `<name prefix>-<prefix>-<name>`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `cae`."
}

variable "infrastructure_subnet_id" {
  type        = string
  description = "Subnet delegated to Microsoft.App/environments (/27 or larger)."
}

variable "infrastructure_resource_group_name" {
  type        = string
  default     = null
  description = "Name for the platform-managed resource group. Null lets Azure name it (ME_...). Changing it re-creates the environment."
}

variable "internal_load_balancer_enabled" {
  type        = bool
  default     = true
  description = "Internal only: apps get a private IP and no public endpoint."
}

variable "zone_redundancy_enabled" {
  type        = bool
  default     = false
  description = "Spread replicas across zones (region must support zones). Set at creation."
}

variable "mutual_tls_enabled" {
  type        = bool
  default     = false
  description = "mTLS between apps in the environment."
}

variable "dedicated_workload_profiles" {
  type = list(object({
    name                  = string
    workload_profile_type = string
    minimum_count         = number
    maximum_count         = number
  }))
  default     = []
  nullable    = false
  description = "Dedicated profiles (for example `{ name = \"d4\", workload_profile_type = \"D4\", minimum_count = 0, maximum_count = 2 }`). Consumption is always added."
}

variable "identity_ids" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "User-assigned identities for the environment itself (for example to pull certificates from Key Vault)."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for console and system logs (sent with logs_destination azure-monitor and a diagnostic setting). Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}

variable "private_dns_zone" {
  type = object({
    virtual_network_ids = map(string)
    resource_group_name = optional(string)
  })
  default     = null
  description = "Create a private zone for the environment's default domain with `*` and `@` records to its static IP, linked to these VNets (keyed by stable names). Internal environments only."
}
