variable "resource_groups" {
  type = map(object({
    name       = optional(string)
    prefix     = optional(string)
    lock_level = optional(string, "CanNotDelete")
    tags       = optional(map(string), {})
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Resource groups to create, keyed by a stable key.
- `name`: full name; overrides the generated `<name prefix>-<prefix>-rg`.
- `lock_level`: `CanNotDelete` (default, also used when null), `ReadOnly`, or `none` for no lock. Use `none` for groups that a DR test deletes.
EOT

  validation {
    condition     = alltrue([for rg in values(var.resource_groups) : contains(["CanNotDelete", "ReadOnly", "none"], rg.lock_level)])
    error_message = "lock_level must be CanNotDelete, ReadOnly or none."
  }
}
