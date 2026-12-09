variable "resource_group_name" {
  type        = string
  description = "Resource group for the job."
}

variable "name" {
  type        = string
  description = "Job name (2 to 32 characters)."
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
