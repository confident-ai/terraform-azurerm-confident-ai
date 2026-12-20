# --- Cluster ---
output "cluster_name" {
  description = "AKS cluster name."
  value       = module.aks.cluster_name
}

output "configure_kubectl" {
  description = "Command to point kubectl at the cluster."
  value       = "az aks get-credentials --resource-group ${var.confident_resource_group_name} --name ${module.aks.cluster_name}"
}

# --- Data plane (wire these into the Helm chart) ---
output "database_url" {
  description = "PostgreSQL connection string (Helm secrets.data.DATABASE_URL)."
  value       = module.storage.database_url
  sensitive   = true
}

output "storage_account_name" {
  description = "Storage account name (Helm storage.azure.storageAccountName)."
  value       = module.storage.storage_account_name
}

output "storage_connection_string" {
  description = "Helm secrets.data.AZURE_STORAGE_CONNECTION_STRING."
  value       = module.storage.storage_connection_string
  sensitive   = true
}

output "test_cases_container" {
  description = "Blob container for test cases (Helm storage.testCasesBucket)."
  value       = module.storage.test_cases_container
}

output "payloads_container" {
  description = "Blob container for payloads (Helm storage.payloadsBucket)."
  value       = module.storage.payloads_container
}

output "exports_container" {
  description = "Blob container for exports (Helm storage.exportsBucket)."
  value       = module.storage.exports_container
}

output "ingestion_container" {
  description = "Blob container for staged trace payloads (Helm storage.ingestionBucket)."
  value       = module.storage.ingestion_container
}

output "clickhouse_backup_container" {
  description = "Blob container for ClickHouse backups (Helm clickhouse.backup.azure.container; null unless enabled)."
  value       = module.storage.clickhouse_backup_container
}

output "code_executor_function_url" {
  description = "Helm codeExecutor.azure.functionUrl base (append /api/execute). Null when disabled."
  value       = local.create_function ? module.function[0].function_url : null
}

output "key_vault_uri" {
  description = "Helm externalSecrets.azure.vaultUrl (null unless confident_create_key_vault=true)."
  value       = module.storage.key_vault_uri
}

output "redis_url" {
  description = "Managed Redis URL (Helm redis.externalUrl; null unless confident_managed_redis_enabled=true)."
  value       = module.storage.redis_url
  sensitive   = true
}

output "helm_values" {
  description = "Helm values for everything this module provisions, as YAML with no secret values. Still set secrets.data.DATABASE_URL (database_url), secrets.data.AZURE_STORAGE_CONNECTION_STRING (storage_connection_string), the code executor function key in secrets.data when the code executor is on, and redis.externalUrl (redis_url) when managed Redis is on, or keep them in Key Vault."
  value       = yamlencode(local.helm_values)
}
