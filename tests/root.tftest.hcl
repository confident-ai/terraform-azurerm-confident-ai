mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000001"
      subscription_id = "00000000-0000-0000-0000-000000000002"
    }
  }

  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.ContainerService/managedClusters/confidentai-stage-aks"
    }
  }

  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/confident"
      principal_id = "00000000-0000-0000-0000-000000000005"
      client_id    = "00000000-0000-0000-0000-000000000006"
    }
  }

  mock_resource "azurerm_storage_account" {
    defaults = {
      id                        = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Storage/storageAccounts/confidentaissa"
      primary_connection_string = "DefaultEndpointsProtocol=https;AccountName=confidentaissa;AccountKey=mock-storage-account-key"
      primary_access_key        = "mock-storage-account-key"
    }
  }

  mock_resource "azurerm_service_plan" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Web/serverFarms/confidentai-stage-codesandbox-plan"
    }
  }

  mock_resource "azurerm_linux_function_app" {
    defaults = {
      default_hostname = "confidentai-stage-codesandbox.azurewebsites.net"
    }
  }

  mock_resource "azurerm_private_dns_zone" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/privateDnsZones/confident.private.postgres.database.azure.com"
    }
  }

  mock_resource "azurerm_postgresql_flexible_server" {
    defaults = {
      id   = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.DBforPostgreSQL/flexibleServers/azewdposcais001"
      fqdn = "azewdposcais001.postgres.database.azure.com"
    }
  }

  mock_resource "azurerm_key_vault" {
    defaults = {
      id        = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.KeyVault/vaults/caiskv"
      vault_uri = "https://caiskv.vault.azure.net/"
    }
  }

  mock_resource "azurerm_managed_redis" {
    defaults = {
      id       = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Cache/redisEnterprise/confidentai-stage-redis"
      hostname = "confidentai-stage-redis.centralus.redis.azure.net"
    }
  }
}

mock_provider "random" {
  mock_resource "random_password" {
    defaults = {
      result = "mock-generated-postgres-password"
    }
  }
}

variables {
  confident_resource_group_name = "confident-rg"
  confident_virtual_network_id  = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet"
  confident_aks_subnet_id       = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/aks"
  confident_database_subnet_id  = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/postgres"
  confident_acr_login_server    = "acme.azurecr.io"
}

run "existing_outputs_are_unchanged" {
  assert {
    condition     = output.cluster_name == "confidentai-stage-aks"
    error_message = "cluster_name changed."
  }

  assert {
    condition     = output.configure_kubectl == "az aks get-credentials --resource-group confident-rg --name confidentai-stage-aks"
    error_message = "configure_kubectl changed."
  }

  assert {
    condition     = output.storage_account_name == "confidentaissa"
    error_message = "storage_account_name changed."
  }

  assert {
    condition     = output.test_cases_container == "testcases" && output.payloads_container == "payloads"
    error_message = "Existing container outputs changed."
  }

  assert {
    condition     = output.clickhouse_backup_container == null && output.key_vault_uri == null && output.redis_url == null
    error_message = "Optional outputs must stay null when their feature is off."
  }

  assert {
    condition     = output.code_executor_function_url == "https://confidentai-stage-codesandbox.azurewebsites.net"
    error_message = "code_executor_function_url changed."
  }

  assert {
    condition     = output.database_url == "postgresql://confident:mock-generated-postgres-password@azewdposcais001.postgres.database.azure.com:5432/confident_db"
    error_message = "database_url changed."
  }
}

run "new_container_outputs" {
  assert {
    condition     = output.exports_container == "exports"
    error_message = "exports_container is wrong."
  }

  assert {
    condition     = output.ingestion_container == "ingestion"
    error_message = "ingestion_container is wrong."
  }
}

run "helm_values_with_defaults" {
  assert {
    condition = yamldecode(output.helm_values) == {
      config = {
        cloudProvider      = "AZURE"
        isAzureEnvironment = true
      }
      storage = {
        testCasesBucket = "testcases"
        payloadsBucket  = "payloads"
        exportsBucket   = "exports"
        ingestionBucket = "ingestion"
        azure = {
          storageAccountName = "confidentaissa"
        }
      }
      codeExecutor = {
        provider = "AZURE_FUNCTIONS"
        azure = {
          functionUrl = "https://confidentai-stage-codesandbox.azurewebsites.net/api/execute"
        }
      }
    }
    error_message = "helm_values does not match the defaults."
  }
}

run "helm_values_without_code_executor" {
  variables {
    confident_code_executor_enabled = false
    confident_acr_login_server      = ""
  }

  assert {
    condition     = !contains(keys(yamldecode(output.helm_values)), "codeExecutor")
    error_message = "codeExecutor must be left out when the code executor is off."
  }

  assert {
    condition     = output.code_executor_function_url == null
    error_message = "code_executor_function_url must be null when the code executor is off."
  }
}

run "helm_values_with_every_feature" {
  variables {
    confident_create_key_vault                    = true
    confident_managed_redis_enabled               = true
    confident_redis_private_endpoint_subnet_id    = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/endpoints"
    confident_clickhouse_backup_container_enabled = true
    confident_psql_password                       = "mock-supplied-postgres-password"
  }

  assert {
    condition     = yamldecode(output.helm_values).redis == { internal = false }
    error_message = "Managed Redis must turn off the bundled Redis without putting the URL in helm_values."
  }

  assert {
    condition = yamldecode(output.helm_values).secrets == {
      externalSecrets = {
        enabled     = true
        provider    = "azurekv"
        createStore = true
        azure = {
          vaultUrl = "https://caiskv.vault.azure.net/"
          tenantId = "00000000-0000-0000-0000-000000000001"
        }
      }
    }
    error_message = "Key Vault must wire the External Secrets store."
  }

  assert {
    condition = yamldecode(output.helm_values).clickhouse == {
      backup = {
        enabled  = true
        provider = "azure"
        azure = {
          container = "chbackups"
        }
      }
    }
    error_message = "The ClickHouse backup container must be wired."
  }

  assert {
    condition = alltrue([
      for secret in ["mock-storage-account-key", "mock-supplied-postgres-password", "AccountKey", "postgresql://", "rediss://", "DATABASE_URL", "AZURE_STORAGE_CONNECTION_STRING"] :
      !strcontains(output.helm_values, secret)
    ])
    error_message = "helm_values must not carry secret values."
  }
}
