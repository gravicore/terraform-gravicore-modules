variable "resource_group_name" {
  type        = string
  description = "Resource group for the app."
}

variable "name" {
  type        = string
  description = "App name (2 to 32 characters). Unique within the environment, which already carries the naming prefix."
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
