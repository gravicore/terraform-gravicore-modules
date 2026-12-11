# ----------------------------------------------------------------------------------------------------------------------
# CAF resource
# ----------------------------------------------------------------------------------------------------------------------

module "azure_region" {
  source       = "../regions"
  azure_region = var.az_region
}

locals {
  resource      = one(concat(azurerm_container_app.default, azurerm_container_app.image_managed_externally))
  app_full_name = coalesce(var.name_override, join(var.delimiter, compact([local.name_prefix, var.app_name, var.name])))
}

resource "azurerm_container_app" "default" {
  count = var.create && !var.ignore_image_changes ? 1 : 0

  name                         = local.app_full_name
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = var.workload_profile_name
  max_inactive_revisions       = var.max_inactive_revisions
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

  # Key Vault references only: values are resolved by the platform at runtime and never stored in Terraform state.
  dynamic "secret" {
    for_each = var.secrets
    content {
      name                = secret.key
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity_id
    }
  }

  dynamic "ingress" {
    for_each = var.ingress == null ? [] : [var.ingress]
    content {
      target_port                = ingress.value.target_port
      external_enabled           = ingress.value.external_enabled
      transport                  = ingress.value.transport
      allow_insecure_connections = false

      traffic_weight {
        latest_revision = true
        percentage      = 100
      }

      dynamic "ip_security_restriction" {
        for_each = ingress.value.allowed_ip_ranges
        content {
          name             = ip_security_restriction.key
          action           = "Allow"
          ip_address_range = ip_security_restriction.value
        }
      }
    }
  }

  template {
    min_replicas                     = var.min_replicas
    max_replicas                     = var.max_replicas
    termination_grace_period_seconds = var.termination_grace_period_seconds
    revision_suffix                  = var.revision_suffix

    dynamic "init_container" {
      for_each = var.init_containers
      content {
        name    = init_container.value.name
        image   = init_container.value.image
        cpu     = init_container.value.cpu
        memory  = init_container.value.memory
        command = init_container.value.command
        args    = init_container.value.args

        dynamic "env" {
          for_each = init_container.value.env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = init_container.value.secret_env
          content {
            name        = env.key
            secret_name = env.value
          }
        }
      }
    }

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

        dynamic "liveness_probe" {
          for_each = container.value.liveness_probe == null ? [] : [container.value.liveness_probe]
          content {
            transport               = liveness_probe.value.transport
            port                    = liveness_probe.value.port
            path                    = liveness_probe.value.transport == "TCP" ? null : liveness_probe.value.path
            initial_delay           = liveness_probe.value.initial_delay
            interval_seconds        = liveness_probe.value.interval_seconds
            timeout                 = liveness_probe.value.timeout
            failure_count_threshold = liveness_probe.value.failure_count_threshold
          }
        }

        dynamic "readiness_probe" {
          for_each = container.value.readiness_probe == null ? [] : [container.value.readiness_probe]
          content {
            transport               = readiness_probe.value.transport
            port                    = readiness_probe.value.port
            path                    = readiness_probe.value.transport == "TCP" ? null : readiness_probe.value.path
            initial_delay           = readiness_probe.value.initial_delay
            interval_seconds        = readiness_probe.value.interval_seconds
            timeout                 = readiness_probe.value.timeout
            failure_count_threshold = readiness_probe.value.failure_count_threshold
          }
        }

        dynamic "startup_probe" {
          for_each = container.value.startup_probe == null ? [] : [container.value.startup_probe]
          content {
            transport               = startup_probe.value.transport
            port                    = startup_probe.value.port
            path                    = startup_probe.value.transport == "TCP" ? null : startup_probe.value.path
            initial_delay           = startup_probe.value.initial_delay
            interval_seconds        = startup_probe.value.interval_seconds
            timeout                 = startup_probe.value.timeout
            failure_count_threshold = startup_probe.value.failure_count_threshold
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z][a-z0-9-]{0,30}[a-z0-9]$", local.app_full_name)) && !strcontains(local.app_full_name, "--")
      error_message = "Container app name '${local.app_full_name}' must be 2 to 32 lowercase letters, digits and single hyphens, starting with a letter. Set name_override to a shorter name."
    }
    precondition {
      condition = alltrue(flatten([
        for c in concat(var.containers, var.init_containers) : [for s in values(c.secret_env) : contains(keys(var.secrets), s)]
      ]))
      error_message = "Every secret_env value must name a key in var.secrets."
    }
  }
}

# Same as "default", but image changes made outside Terraform (for example `az containerapp update --image` from CI)
# are ignored. ignore_changes can't be conditional, so the toggle selects one of two otherwise identical blocks.
# Keep both blocks in sync.
resource "azurerm_container_app" "image_managed_externally" {
  count = var.create && var.ignore_image_changes ? 1 : 0

  name                         = local.app_full_name
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = var.workload_profile_name
  max_inactive_revisions       = var.max_inactive_revisions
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

  # Key Vault references only: values are resolved by the platform at runtime and never stored in Terraform state.
  dynamic "secret" {
    for_each = var.secrets
    content {
      name                = secret.key
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity_id
    }
  }

  dynamic "ingress" {
    for_each = var.ingress == null ? [] : [var.ingress]
    content {
      target_port                = ingress.value.target_port
      external_enabled           = ingress.value.external_enabled
      transport                  = ingress.value.transport
      allow_insecure_connections = false

      traffic_weight {
        latest_revision = true
        percentage      = 100
      }

      dynamic "ip_security_restriction" {
        for_each = ingress.value.allowed_ip_ranges
        content {
          name             = ip_security_restriction.key
          action           = "Allow"
          ip_address_range = ip_security_restriction.value
        }
      }
    }
  }

  template {
    min_replicas                     = var.min_replicas
    max_replicas                     = var.max_replicas
    termination_grace_period_seconds = var.termination_grace_period_seconds
    revision_suffix                  = var.revision_suffix

    dynamic "init_container" {
      for_each = var.init_containers
      content {
        name    = init_container.value.name
        image   = init_container.value.image
        cpu     = init_container.value.cpu
        memory  = init_container.value.memory
        command = init_container.value.command
        args    = init_container.value.args

        dynamic "env" {
          for_each = init_container.value.env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = init_container.value.secret_env
          content {
            name        = env.key
            secret_name = env.value
          }
        }
      }
    }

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

        dynamic "liveness_probe" {
          for_each = container.value.liveness_probe == null ? [] : [container.value.liveness_probe]
          content {
            transport               = liveness_probe.value.transport
            port                    = liveness_probe.value.port
            path                    = liveness_probe.value.transport == "TCP" ? null : liveness_probe.value.path
            initial_delay           = liveness_probe.value.initial_delay
            interval_seconds        = liveness_probe.value.interval_seconds
            timeout                 = liveness_probe.value.timeout
            failure_count_threshold = liveness_probe.value.failure_count_threshold
          }
        }

        dynamic "readiness_probe" {
          for_each = container.value.readiness_probe == null ? [] : [container.value.readiness_probe]
          content {
            transport               = readiness_probe.value.transport
            port                    = readiness_probe.value.port
            path                    = readiness_probe.value.transport == "TCP" ? null : readiness_probe.value.path
            initial_delay           = readiness_probe.value.initial_delay
            interval_seconds        = readiness_probe.value.interval_seconds
            timeout                 = readiness_probe.value.timeout
            failure_count_threshold = readiness_probe.value.failure_count_threshold
          }
        }

        dynamic "startup_probe" {
          for_each = container.value.startup_probe == null ? [] : [container.value.startup_probe]
          content {
            transport               = startup_probe.value.transport
            port                    = startup_probe.value.port
            path                    = startup_probe.value.transport == "TCP" ? null : startup_probe.value.path
            initial_delay           = startup_probe.value.initial_delay
            interval_seconds        = startup_probe.value.interval_seconds
            timeout                 = startup_probe.value.timeout
            failure_count_threshold = startup_probe.value.failure_count_threshold
          }
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [template[0].container[0].image, template[0].container[1].image, template[0].container[2].image, template[0].container[3].image, template[0].init_container[0].image, template[0].init_container[1].image]

    precondition {
      condition     = can(regex("^[a-z][a-z0-9-]{0,30}[a-z0-9]$", local.app_full_name)) && !strcontains(local.app_full_name, "--")
      error_message = "Container app name '${local.app_full_name}' must be 2 to 32 lowercase letters, digits and single hyphens, starting with a letter. Set name_override to a shorter name."
    }
    precondition {
      condition = alltrue(flatten([
        for c in concat(var.containers, var.init_containers) : [for s in values(c.secret_env) : contains(keys(var.secrets), s)]
      ]))
      error_message = "Every secret_env value must name a key in var.secrets."
    }
  }
}
