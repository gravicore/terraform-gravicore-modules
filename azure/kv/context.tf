# ----------------------------------------------------------------------------------------------------------------------
# Platform context: identical in every azurerm 5.x module. Naming is
# <namespace>-<environment>-<stage>-<application>-<region short>-<prefix>-<name>.
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

variable "create" {
  type        = bool
  default     = true
  description = "Set to false to create nothing."
}

variable "az_region" {
  type        = string
  description = "Azure region, in any format the regions module accepts (for example `westus` or `West US`)."
}

variable "namespace" {
  type        = string
  default     = ""
  description = "Organization or client abbreviation."
}

variable "environment" {
  type        = string
  default     = ""
  description = "Isolated environment the module belongs to."
}

variable "stage" {
  type        = string
  default     = ""
  description = "Development stage (for example `dev`, `prd`)."
}

variable "application" {
  type        = string
  default     = ""
  description = "Application name."
}

variable "repository" {
  type        = string
  default     = ""
  description = "Repository that calls the module (tag only)."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags."
}

variable "environment_prefix" {
  type        = string
  default     = ""
  description = "Overrides `<namespace>-<environment>`."
}

variable "stage_prefix" {
  type        = string
  default     = ""
  description = "Overrides `<namespace>-<environment>-<stage>`."
}

variable "delimiter" {
  type        = string
  default     = "-"
  description = "Delimiter between name parts."
}

locals {
  location           = module.azure_region.location
  location_short     = module.azure_region.location_short
  environment_prefix = var.environment_prefix != "" ? var.environment_prefix : join(var.delimiter, compact([var.namespace, var.environment]))
  stage_prefix       = var.stage_prefix != "" ? var.stage_prefix : join(var.delimiter, compact([local.environment_prefix, var.stage]))
  # Prefix for every resource name in the module; callers add a per-resource prefix and the resource-type suffix.
  name_prefix = join(var.delimiter, compact([local.stage_prefix, var.application, local.location_short]))

  tags = merge(
    {
      namespace          = var.namespace
      environment        = var.environment
      environment_prefix = local.environment_prefix
      stage              = var.stage
      module             = local.module_name
      repository         = var.repository
      region             = local.location
      terraform_module   = "gravicore/terraform-gravicore-modules/azure/${local.module_name}"
      stage_prefix       = local.stage_prefix
    },
    var.tags
  )
}
