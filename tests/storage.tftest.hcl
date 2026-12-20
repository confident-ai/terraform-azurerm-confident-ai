mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000001"
      subscription_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

mock_provider "random" {}

variables {
  confident_resource_group_name = "confident-rg"
  confident_azure_region        = "centralus"
  confident_virtual_network_id  = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet"
  confident_database_subnet_id  = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/postgres"
}

run "existing_names_are_unchanged" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = azurerm_storage_account.this.name == "confidentaissa"
    error_message = "The storage account name changed."
  }

  assert {
    condition     = azurerm_postgresql_flexible_server.this.name == "azewdposcais001"
    error_message = "The PostgreSQL server name changed."
  }

  assert {
    condition     = azurerm_private_dns_zone.postgres.name == "confidentai-stage.private.postgres.database.azure.com"
    error_message = "The PostgreSQL private DNS zone name changed."
  }

  assert {
    condition     = azurerm_storage_container.this["test_cases"].name == "testcases" && azurerm_storage_container.this["payloads"].name == "payloads"
    error_message = "The existing container names changed."
  }

  assert {
    condition     = azurerm_postgresql_flexible_server_database.this.name == "confident_db"
    error_message = "The database name changed."
  }
}

run "exports_and_ingestion_containers_are_on_by_default" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = azurerm_storage_container.this["exports"].name == "exports"
    error_message = "The exports container is missing."
  }

  assert {
    condition     = azurerm_storage_container.this["ingestion"].name == "ingestion"
    error_message = "The ingestion container is missing."
  }

  assert {
    condition     = toset(keys(azurerm_storage_container.this)) == toset(["test_cases", "payloads", "exports", "ingestion"])
    error_message = "Unexpected set of containers."
  }

  assert {
    condition     = azurerm_storage_container.this["exports"].container_access_type == "private" && azurerm_storage_container.this["ingestion"].container_access_type == "private"
    error_message = "The new containers must be private."
  }
}

run "ingestion_blobs_expire_after_one_day" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = length(azurerm_storage_management_policy.this) == 1
    error_message = "The lifecycle policy is missing."
  }

  assert {
    condition     = azurerm_storage_management_policy.this[0].rule[0].filters[0].prefix_match == toset(["ingestion/"])
    error_message = "The lifecycle rule must only match the ingestion container."
  }

  assert {
    condition     = azurerm_storage_management_policy.this[0].rule[0].actions[0].base_blob[0].delete_after_days_since_modification_greater_than == 1
    error_message = "Ingestion blobs must expire after one day."
  }

  assert {
    condition     = azurerm_storage_management_policy.this[0].rule[0].actions[0].version[0].delete_after_days_since_creation == 1 && azurerm_storage_management_policy.this[0].rule[0].actions[0].snapshot[0].delete_after_days_since_creation_greater_than == 1
    error_message = "Old versions and snapshots of ingestion blobs must expire too."
  }
}

run "custom_names_and_expiration" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_exports_container                   = "acme-exports"
    confident_ingestion_container                 = "acme-ingestion"
    confident_ingestion_container_expiration_days = 3
  }

  assert {
    condition     = azurerm_storage_container.this["exports"].name == "acme-exports" && azurerm_storage_container.this["ingestion"].name == "acme-ingestion"
    error_message = "Container names must follow the inputs."
  }

  assert {
    condition     = azurerm_storage_management_policy.this[0].rule[0].filters[0].prefix_match == toset(["acme-ingestion/"]) && azurerm_storage_management_policy.this[0].rule[0].actions[0].base_blob[0].delete_after_days_since_modification_greater_than == 3
    error_message = "The lifecycle rule must follow the inputs."
  }
}

run "lifecycle_policy_can_be_left_to_another_owner" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_container_expiration_days = null
  }

  assert {
    condition     = length(azurerm_storage_management_policy.this) == 0
    error_message = "A null expiration must skip the lifecycle policy."
  }

  assert {
    condition     = azurerm_storage_container.this["ingestion"].name == "ingestion"
    error_message = "The ingestion container must still exist."
  }
}

run "expiration_must_be_a_positive_whole_number" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_container_expiration_days = 0
  }

  expect_failures = [var.confident_ingestion_container_expiration_days]
}

run "managed_redis_does_not_evict_and_is_not_clustered" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_managed_redis_enabled            = true
    confident_redis_private_endpoint_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/endpoints"
  }

  assert {
    condition     = azurerm_managed_redis.this[0].name == "confidentai-stage-redis"
    error_message = "The managed Redis name changed."
  }

  assert {
    condition     = azurerm_managed_redis.this[0].default_database[0].eviction_policy == "NoEviction"
    error_message = "Managed Redis must use NoEviction."
  }

  assert {
    condition     = azurerm_managed_redis.this[0].default_database[0].clustering_policy == "NoCluster"
    error_message = "Managed Redis must not be clustered."
  }

  assert {
    condition     = azurerm_managed_redis.this[0].default_database[0].access_keys_authentication_enabled && azurerm_managed_redis.this[0].default_database[0].client_protocol == "Encrypted"
    error_message = "Existing Redis database settings changed."
  }
}

run "no_deletion_locks_by_default" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 0
    error_message = "Deletion locks must be opt-in."
  }
}

run "deletion_locks_cover_every_data_store" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_deletion_locks_enabled           = true
    confident_create_key_vault                 = true
    confident_managed_redis_enabled            = true
    confident_redis_private_endpoint_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/endpoints"
  }

  assert {
    condition     = toset(keys(azurerm_management_lock.this)) == toset(["postgres", "storage", "key_vault", "redis"])
    error_message = "Every data store must be locked."
  }

  assert {
    condition     = alltrue([for lock in azurerm_management_lock.this : lock.lock_level == "CanNotDelete"])
    error_message = "Locks must be CanNotDelete."
  }

  assert {
    condition     = azurerm_management_lock.this["postgres"].scope == "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.DBforPostgreSQL/flexibleServers/azewdposcais001"
    error_message = "The PostgreSQL lock scope is wrong."
  }

  assert {
    condition     = azurerm_management_lock.this["storage"].scope == "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Storage/storageAccounts/confidentaissa"
    error_message = "The Storage account lock scope is wrong."
  }

  assert {
    condition     = azurerm_management_lock.this["key_vault"].scope == "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.KeyVault/vaults/caiskv"
    error_message = "The Key Vault lock scope is wrong."
  }

  assert {
    condition     = azurerm_management_lock.this["redis"].scope == "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/confident-rg/providers/Microsoft.Cache/redisEnterprise/confidentai-stage-redis"
    error_message = "The managed Redis lock scope is wrong."
  }
}
