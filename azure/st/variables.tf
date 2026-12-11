# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "st"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/st"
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
  description = "Resource group for the storage account."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full account name (3 to 24 lowercase letters and digits, globally unique). Overrides the generated name: the name prefix, `prefix` and `st` with delimiters removed. A generated name over 24 characters fails at plan instead of being cut."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part before `st`."
}

variable "account_tier" {
  type        = string
  default     = "Standard"
  description = "`Standard` or `Premium`."
}

variable "account_replication_type" {
  type        = string
  default     = "LRS"
  description = "LRS, ZRS, GRS, RAGRS, GZRS or RAGZRS. Check the region supports zones before picking ZRS or GZRS."
}

variable "access_tier" {
  type        = string
  default     = "Hot"
  description = "`Hot` or `Cool`."
}

variable "is_hns_enabled" {
  type        = bool
  default     = false
  description = "Hierarchical namespace (ADLS Gen2). Changing it re-creates the account."
}

variable "public_network_access" {
  type        = string
  default     = "Disabled"
  description = "`Disabled` (default, private endpoints only) or `Enabled` (firewall rules below apply)."
}

variable "shared_access_key_enabled" {
  type        = bool
  default     = false
  description = "Allow shared key and SAS auth. Off by default; use Entra ID roles."
}

variable "infrastructure_encryption_enabled" {
  type        = bool
  default     = false
  description = "Double encryption at rest. Changing it re-creates the account."
}

variable "blob_versioning_enabled" {
  type        = bool
  default     = false
  description = "Blob versioning. Ignored on hierarchical-namespace accounts."
}

variable "blob_soft_delete_days" {
  type        = number
  default     = 7
  description = "Blob soft-delete retention (1 to 365). Deleted blobs stay recoverable, and billable, for this long."
}

variable "container_soft_delete_days" {
  type        = number
  default     = 7
  description = "Container soft-delete retention (1 to 365)."
}

variable "network_bypass" {
  type        = list(string)
  default     = ["AzureServices"]
  nullable    = false
  description = "Firewall bypass: any of `AzureServices`, `Logging`, `Metrics`, or `[\"None\"]`."
}

variable "allowed_ip_rules" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Public IPs or CIDRs allowed through the firewall when public access is enabled."
}

variable "allowed_subnet_ids" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Subnets (with the Microsoft.Storage service endpoint) allowed through the firewall."
}

variable "resource_access_rules" {
  type = list(object({
    resource_id = string
    tenant_id   = optional(string)
  }))
  default     = []
  nullable    = false
  description = "Resource instance rules: Azure resources (by resource ID) allowed through the firewall with their managed identity."
}

variable "containers" {
  type = map(object({
    name     = optional(string)
    metadata = optional(map(string))
  }))
  default     = {}
  nullable    = false
  description = "Private containers keyed by a stable key; name defaults to the key."
}

variable "management_policy_rules" {
  type = map(object({
    enabled                                = optional(bool, true)
    prefix_match                           = optional(list(string), [])
    blob_types                             = optional(list(string), ["blockBlob"])
    delete_after_days_since_creation       = optional(number)
    delete_after_days_since_modification   = optional(number)
    tier_to_cool_after_days_since_creation = optional(number)
    delete_snapshots_after_days            = optional(number)
    delete_versions_after_days             = optional(number)
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Lifecycle rules keyed by rule name. `prefix_match` starts with the container name (for example `["raw/"]`).
Azure runs lifecycle policies about once a day, so a 30-day rule deletes on day 30 or 31; soft delete then keeps blobs for `blob_soft_delete_days` more.
EOT
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
    container_key        = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Role assignments keyed by a stable key, on the account or, with `container_key`, on one container."
}

variable "private_endpoints" {
  type = map(object({
    subnet_id           = string
    private_dns_zone_id = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Private endpoints keyed by sub-resource (`blob`, `dfs`, `file`, `queue`, `table`, `web`). An ADLS Gen2 account needs both `blob` and `dfs`."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for account metrics and blob logs. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
