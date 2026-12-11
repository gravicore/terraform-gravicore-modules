# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "id"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/id"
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
  description = "Resource group for the identities."
}

variable "identities" {
  type = map(object({
    name = optional(string)
    role_assignments = optional(map(object({
      scope                = string
      role_definition_name = string
      condition            = optional(string)
      description          = optional(string)
    })), {})
    federated_identity_credentials = optional(map(object({
      subject  = string
      issuer   = optional(string, "https://token.actions.githubusercontent.com")
      audience = optional(list(string), ["api://AzureADTokenExchange"])
    })), {})
  }))
  default     = {}
  nullable    = false
  description = <<EOT
User-assigned managed identities keyed by role (for example `app`, `deploy`). Name defaults to `<name prefix>-<key>-id`.
- `role_assignments`: keyed by a stable key, so one identity can hold several roles on the same scope. `condition` is an ABAC condition (version 2.0), for example to limit which roles a deploy identity may assign.
- `federated_identity_credentials`: keyed by credential name. Defaults are GitHub Actions OIDC; set `subject` such as `repo:<org>/<repo>:environment:<env>`.
EOT
}
