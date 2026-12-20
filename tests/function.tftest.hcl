mock_provider "azurerm" {}

variables {
  confident_resource_group_name = "confident-rg"
  confident_azure_region        = "centralus"
  confident_acr_login_server    = "acme.azurecr.io"
}

run "existing_names_are_unchanged" {
  command = plan

  module {
    source = "./modules/function"
  }

  assert {
    condition     = azurerm_linux_function_app.this.name == "confidentai-stage-codesandbox"
    error_message = "The function app name changed."
  }

  assert {
    condition     = azurerm_service_plan.this.name == "confidentai-stage-codesandbox-plan" && azurerm_service_plan.this.sku_name == "EP1"
    error_message = "The function plan changed."
  }

  assert {
    condition     = azurerm_storage_account.this.name == "caissandboxsa"
    error_message = "The function storage account name changed."
  }

  assert {
    condition     = azurerm_linux_function_app.this.https_only
    error_message = "The function must only accept HTTPS."
  }
}

run "acr_admin_credentials_are_optional" {
  command = plan

  module {
    source = "./modules/function"
  }

  assert {
    condition     = azurerm_linux_function_app.this.site_config[0].application_stack[0].docker[0].registry_username == null
    error_message = "An empty ACR admin username must be left unset."
  }
}

run "acr_admin_credentials_pass_through" {
  command = plan

  module {
    source = "./modules/function"
  }

  variables {
    confident_acr_admin_username = "acme"
    confident_acr_admin_password = "mock-acr-password"
  }

  assert {
    condition     = azurerm_linux_function_app.this.site_config[0].application_stack[0].docker[0].registry_username == "acme"
    error_message = "The ACR admin username must be passed through."
  }
}

run "acr_login_server_is_required" {
  command = plan

  module {
    source = "./modules/function"
  }

  variables {
    confident_acr_login_server = ""
  }

  expect_failures = [var.confident_acr_login_server]
}
