# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "caj"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/caj"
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
  description = "Resource group for the job."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full name (2 to 32 characters). Overrides the generated `<name prefix>-<app_name>-caj`, which is often too long for the 32-character limit."
}

variable "app_name" {
  type        = string
  description = "Short job name used in the generated name (for example `api`, `scheduler`)."
}

variable "container_app_environment_id" {
  type        = string
  description = "Environment ID (cae module `id` output)."
}

variable "workload_profile_name" {
  type        = string
  default     = "Consumption"
  description = "Workload profile to run on."
}

variable "replica_timeout_in_seconds" {
  type        = number
  default     = 1800
  description = "Maximum run time of one execution."
}

variable "replica_retry_limit" {
  type        = number
  default     = 0
  description = "Retries for a failed replica."
}

variable "identity_ids" {
  type        = list(string)
  description = "User-assigned identities for the job."
}

variable "registry" {
  type = object({
    server      = string
    identity_id = string
  })
  default     = null
  description = "Private registry to pull from with a managed identity (needs AcrPull)."
}

variable "secrets" {
  type = map(object({
    key_vault_secret_id = string
    identity_id         = string
  }))
  default     = {}
  nullable    = false
  description = "Secrets keyed by secret name, each a Key Vault reference read with a managed identity."
}

variable "trigger" {
  type = object({
    type                     = string
    cron_expression          = optional(string)
    parallelism              = optional(number, 1)
    replica_completion_count = optional(number, 1)
    min_executions           = optional(number, 0)
    max_executions           = optional(number, 10)
    rules = optional(list(object({
      name           = string
      type           = string
      metadata       = map(string)
      identity_id    = optional(string)
      authentication = optional(map(string), {})
    })), [])
  })
  default     = { type = "manual" }
  description = <<EOT
How executions start.
- `manual`: started by CLI or API (for example a database migration step in CI).
- `schedule`: `cron_expression` in UTC.
- `event`: KEDA scale `rules` (for example type `github-runner` for self-hosted CI runners); `authentication` maps a trigger parameter to a secret name.
EOT

  validation {
    condition     = contains(["manual", "schedule", "event"], var.trigger.type)
    error_message = "trigger.type must be manual, schedule or event."
  }
}

variable "containers" {
  type = list(object({
    name       = string
    image      = string
    cpu        = number
    memory     = string
    command    = optional(list(string))
    args       = optional(list(string))
    env        = optional(map(string), {})
    secret_env = optional(map(string), {})
  }))
  description = "Containers. `secret_env` maps an env var name to a key in `secrets`."
}

variable "ignore_image_changes" {
  type        = bool
  default     = false
  description = "Ignore container image changes made outside Terraform, for pipelines that roll images with `az containerapp update --image`. Terraform then sets the image only at creation. Choose at creation: switching later moves the resource to another address (use a `moved` block)."
}
