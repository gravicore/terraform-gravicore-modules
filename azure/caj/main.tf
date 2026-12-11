# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  resource      = one(concat(azurerm_container_app_job.default, azurerm_container_app_job.image_managed_externally))
  app_full_name = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.app_name, var.name])))
}

resource "azurerm_container_app_job" "default" {
  count = var.create && !var.ignore_image_changes ? 1 : 0

  name                         = local.app_full_name
  location                     = local.location
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  workload_profile_name        = var.workload_profile_name
  replica_timeout_in_seconds   = var.replica_timeout_in_seconds
  replica_retry_limit          = var.replica_retry_limit
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = var.identity_ids
  }

  dynamic "registry" {
    for_each = var.registry == null ? [] : [var.registry]
    content {
      server   = registry.value.server
      identity = registry.value.identity_id
    }
  }

  dynamic "secret" {
    for_each = var.secrets
    content {
      name                = secret.key
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity_id
    }
  }

  dynamic "manual_trigger_config" {
    for_each = var.trigger.type == "manual" ? [1] : []
    content {
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count
    }
  }

  dynamic "schedule_trigger_config" {
    for_each = var.trigger.type == "schedule" ? [1] : []
    content {
      cron_expression          = var.trigger.cron_expression
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count
    }
  }

  dynamic "event_trigger_config" {
    for_each = var.trigger.type == "event" ? [1] : []
    content {
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count

      scale {
        min_executions = var.trigger.min_executions
        max_executions = var.trigger.max_executions

        dynamic "rules" {
          for_each = var.trigger.rules
          content {
            name             = rules.value.name
            custom_rule_type = rules.value.type
            metadata         = rules.value.metadata
            identity_id      = rules.value.identity_id

            dynamic "authentication" {
              for_each = rules.value.authentication
              content {
                trigger_parameter = authentication.key
                secret_name       = authentication.value
              }
            }
          }
        }
      }
    }
  }

  template {
    dynamic "container" {
      for_each = var.containers
      content {
        name    = container.value.name
        image   = container.value.image
        cpu     = container.value.cpu
        memory  = container.value.memory
        command = container.value.command
        args    = container.value.args

        dynamic "env" {
          for_each = container.value.env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = container.value.secret_env
          content {
            name        = env.key
            secret_name = env.value
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z][a-z0-9-]{0,30}[a-z0-9]$", local.app_full_name)) && !strcontains(local.app_full_name, "--")
      error_message = "Job name '${local.app_full_name}' must be 2 to 32 lowercase letters, digits and single hyphens, starting with a letter. Set name_override to a shorter name."
    }
    precondition {
      condition     = var.trigger.type != "schedule" || var.trigger.cron_expression != null
      error_message = "A schedule trigger needs cron_expression."
    }
    precondition {
      condition     = var.trigger.type != "event" || length(var.trigger.rules) > 0
      error_message = "An event trigger needs at least one scale rule."
    }
    precondition {
      condition     = alltrue(flatten([for c in var.containers : [for s in values(c.secret_env) : contains(keys(var.secrets), s)]]))
      error_message = "Every secret_env value must name a key in var.secrets."
    }
  }
}

# Same as "default", but image changes made outside Terraform (for example `az containerapp update --image` from CI)
# are ignored. ignore_changes can't be conditional, so the toggle selects one of two otherwise identical blocks.
# Keep both blocks in sync.
resource "azurerm_container_app_job" "image_managed_externally" {
  count = var.create && var.ignore_image_changes ? 1 : 0

  name                         = local.app_full_name
  location                     = local.location
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  workload_profile_name        = var.workload_profile_name
  replica_timeout_in_seconds   = var.replica_timeout_in_seconds
  replica_retry_limit          = var.replica_retry_limit
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = var.identity_ids
  }

  dynamic "registry" {
    for_each = var.registry == null ? [] : [var.registry]
    content {
      server   = registry.value.server
      identity = registry.value.identity_id
    }
  }

  dynamic "secret" {
    for_each = var.secrets
    content {
      name                = secret.key
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity_id
    }
  }

  dynamic "manual_trigger_config" {
    for_each = var.trigger.type == "manual" ? [1] : []
    content {
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count
    }
  }

  dynamic "schedule_trigger_config" {
    for_each = var.trigger.type == "schedule" ? [1] : []
    content {
      cron_expression          = var.trigger.cron_expression
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count
    }
  }

  dynamic "event_trigger_config" {
    for_each = var.trigger.type == "event" ? [1] : []
    content {
      parallelism              = var.trigger.parallelism
      replica_completion_count = var.trigger.replica_completion_count

      scale {
        min_executions = var.trigger.min_executions
        max_executions = var.trigger.max_executions

        dynamic "rules" {
          for_each = var.trigger.rules
          content {
            name             = rules.value.name
            custom_rule_type = rules.value.type
            metadata         = rules.value.metadata
            identity_id      = rules.value.identity_id

            dynamic "authentication" {
              for_each = rules.value.authentication
              content {
                trigger_parameter = authentication.key
                secret_name       = authentication.value
              }
            }
          }
        }
      }
    }
  }

  template {
    dynamic "container" {
      for_each = var.containers
      content {
        name    = container.value.name
        image   = container.value.image
        cpu     = container.value.cpu
        memory  = container.value.memory
        command = container.value.command
        args    = container.value.args

        dynamic "env" {
          for_each = container.value.env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = container.value.secret_env
          content {
            name        = env.key
            secret_name = env.value
          }
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [template[0].container[0].image, template[0].container[1].image, template[0].container[2].image, template[0].container[3].image]

    precondition {
      condition     = can(regex("^[a-z][a-z0-9-]{0,30}[a-z0-9]$", local.app_full_name)) && !strcontains(local.app_full_name, "--")
      error_message = "Job name '${local.app_full_name}' must be 2 to 32 lowercase letters, digits and single hyphens, starting with a letter. Set name_override to a shorter name."
    }
    precondition {
      condition     = var.trigger.type != "schedule" || var.trigger.cron_expression != null
      error_message = "A schedule trigger needs cron_expression."
    }
    precondition {
      condition     = var.trigger.type != "event" || length(var.trigger.rules) > 0
      error_message = "An event trigger needs at least one scale rule."
    }
    precondition {
      condition     = alltrue(flatten([for c in var.containers : [for s in values(c.secret_env) : contains(keys(var.secrets), s)]]))
      error_message = "Every secret_env value must name a key in var.secrets."
    }
  }
}
