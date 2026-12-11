# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "kv"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/kv"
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
  description = "Resource group for the vault."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full vault name (3 to 24 characters, globally unique). Overrides the generated `<name prefix>-<prefix>-<name>`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `kv`."
}

variable "sku_name" {
  type        = string
  default     = "standard"
  description = "`standard` or `premium`."
}

variable "purge_protection_enabled" {
  type        = bool
  default     = true
  description = "Purge protection. Once on it can't be turned off, and a deleted vault's name stays reserved for the retention period."
}

variable "soft_delete_retention_days" {
  type        = number
  default     = 90
  description = "Soft-delete retention, 7 to 90 days."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "Public network access. Off by default; reach the vault through the private endpoint."
}

variable "trusted_services_bypass" {
  type        = bool
  default     = true
  description = "Let trusted Azure services through the firewall."
}

variable "allowed_ip_rules" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Public IPs or CIDRs allowed through the firewall. Only applies when public access is on."
}

variable "deployer_role_names" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Roles to grant the identity running Terraform on this vault (for example `Key Vault Secrets Officer` if the caller writes secrets). Empty by default: this module writes no secrets."
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Role assignments on the vault keyed by a stable key (for example `app = { principal_id = ..., role_definition_name = \"Key Vault Secrets User\" }`)."
}

variable "private_endpoint" {
  type = object({
    subnet_id           = string
    private_dns_zone_id = optional(string)
    resource_group_name = optional(string)
  })
  default     = null
  description = "Private endpoint for the `vault` sub-resource. `private_dns_zone_id` is the `privatelink.vaultcore.azure.net` zone."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for audit logs and metrics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
