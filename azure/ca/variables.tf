# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "ca"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/ca"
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
  description = "Resource group for the app."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full name (2 to 32 characters). Overrides the generated `<name prefix>-<app_name>-ca`, which is often too long for the 32-character limit."
}

variable "app_name" {
  type        = string
  description = "Short app name used in the generated name (for example `api`, `scheduler`)."
}

variable "container_app_environment_id" {
  type        = string
  description = "Environment ID (cae module `id` output)."
}

variable "workload_profile_name" {
  type        = string
  default     = "Consumption"
  description = "Workload profile to run on (cae module `workload_profile_names`)."
}

variable "max_inactive_revisions" {
  type        = number
  default     = 5
  description = "Inactive revisions to keep for rollback."
}

variable "identity_ids" {
  type        = list(string)
  description = "User-assigned identities for the app. Include the one used for the registry and Key Vault secrets."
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
  description = "App secrets keyed by secret name (lowercase letters, digits, hyphens), each a Key Vault reference (versionless secret URI) read with a managed identity that has Key Vault Secrets User. Only this app gets them."
}

variable "ingress" {
  type = object({
    target_port       = number
    external_enabled  = optional(bool, false)
    transport         = optional(string, "auto")
    allowed_ip_ranges = optional(map(string), {})
  })
  default     = null
  description = <<EOT
HTTP ingress. `external_enabled = true` means reachable from outside the environment (still private in an internal environment).
`allowed_ip_ranges`: allow-list keyed by rule name (for example `{ vpn = "10.0.0.0/16" }`). Empty allows all.
EOT
}

variable "min_replicas" {
  type        = number
  default     = 1
  description = "Minimum replicas. 0 allows scale to zero."
}

variable "max_replicas" {
  type        = number
  default     = 1
  description = "Maximum replicas."
}

variable "termination_grace_period_seconds" {
  type        = number
  default     = null
  description = "Seconds to wait after SIGTERM before killing the replica."
}

variable "revision_suffix" {
  type        = string
  default     = null
  description = "Optional revision suffix (for example the image tag)."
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
    liveness_probe = optional(object({
      transport               = optional(string, "HTTP")
      port                    = number
      path                    = optional(string, "/")
      initial_delay           = optional(number)
      interval_seconds        = optional(number)
      timeout                 = optional(number)
      failure_count_threshold = optional(number)
    }))
    readiness_probe = optional(object({
      transport               = optional(string, "HTTP")
      port                    = number
      path                    = optional(string, "/")
      initial_delay           = optional(number)
      interval_seconds        = optional(number)
      timeout                 = optional(number)
      failure_count_threshold = optional(number)
    }))
    startup_probe = optional(object({
      transport               = optional(string, "HTTP")
      port                    = number
      path                    = optional(string, "/")
      initial_delay           = optional(number)
      interval_seconds        = optional(number)
      timeout                 = optional(number)
      failure_count_threshold = optional(number)
    }))
  }))
  description = "Containers. `env` holds plain values; `secret_env` maps an env var name to a key in `secrets`. `memory` is like `2Gi` and must match the CPU ratio of the profile."
}

variable "init_containers" {
  type = list(object({
    name       = string
    image      = string
    cpu        = optional(number)
    memory     = optional(string)
    command    = optional(list(string))
    args       = optional(list(string))
    env        = optional(map(string), {})
    secret_env = optional(map(string), {})
  }))
  default     = []
  nullable    = false
  description = "Init containers that run to completion before the app containers start."
}

variable "ignore_image_changes" {
  type        = bool
  default     = false
  description = "Ignore container image changes made outside Terraform, for pipelines that roll images with `az containerapp update --image`. Terraform then sets the image only at creation. Choose at creation: switching later moves the resource to another address (use a `moved` block)."
}
