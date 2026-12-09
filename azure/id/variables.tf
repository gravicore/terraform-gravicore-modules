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
User-assigned managed identities keyed by role (for example `airflow`, `deploy`). Name defaults to `<name prefix>-<key>-id`.
- `role_assignments`: keyed by a stable key, so one identity can hold several roles on the same scope. `condition` is an ABAC condition (version 2.0), for example to limit which roles a deploy identity may assign.
- `federated_identity_credentials`: keyed by credential name. Defaults are GitHub Actions OIDC; set `subject` such as `repo:<org>/<repo>:environment:<env>`.
EOT
}
