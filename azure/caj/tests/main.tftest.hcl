mock_provider "azurerm" {}

variables {
  az_region                    = "westus"
  namespace                    = "ex"
  stage                        = "dev"
  resource_group_name          = "rg-example"
  app_name                     = "migrate"
  container_app_environment_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.App/managedEnvironments/cae"
  identity_ids                 = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app"]
  containers                   = [{ name = "migrate", image = "example.azurecr.io/app:1", cpu = 0.5, memory = "1Gi", args = ["db", "migrate"] }]
}

run "manual_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_container_app_job.default[0].manual_trigger_config) == 1 && length(azurerm_container_app_job.default[0].schedule_trigger_config) == 0
    error_message = "Manual trigger expected."
  }
}

run "schedule" {
  command = plan
  variables {
    trigger = { type = "schedule", cron_expression = "0 2 * * *" }
  }

  assert {
    condition     = azurerm_container_app_job.default[0].schedule_trigger_config[0].cron_expression == "0 2 * * *"
    error_message = "Cron expected."
  }
}

run "event_runner" {
  command = plan
  variables {
    secrets = {
      gh-app-key = {
        key_vault_secret_id = "https://kv-example.vault.azure.net/secrets/gh-app-key"
        identity_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app"
      }
    }
    trigger = {
      type = "event"
      rules = [{
        name           = "github-runner"
        type           = "github-runner"
        metadata       = { owner = "example-org", runnerScope = "repo", repos = "example-repo", labels = "in-vnet" }
        authentication = { appKey = "gh-app-key" }
      }]
    }
  }

  assert {
    condition     = azurerm_container_app_job.default[0].event_trigger_config[0].scale[0].rules[0].authentication[0].secret_name == "gh-app-key"
    error_message = "Scale rule auth expected."
  }
}

run "schedule_needs_cron" {
  command = plan
  variables {
    trigger = { type = "schedule" }
  }
  expect_failures = [azurerm_container_app_job.default[0]]
}

run "ignore_image_changes_selects_the_other_block" {
  command = plan
  variables {
    ignore_image_changes = true
  }

  assert {
    condition     = length(azurerm_container_app_job.default) == 0 && length(azurerm_container_app_job.image_managed_externally) == 1
    error_message = "The toggle should use the image_managed_externally block."
  }
}
