output "configure_kubectl" {
  description = "Run this to point kubectl at the cluster."
  value       = module.confident_ai.configure_kubectl
}

output "helm_values" {
  description = "Values for the confident-ai Helm chart."
  value       = module.confident_ai.helm_values
}

output "key_vault_uri" {
  description = "Key Vault the External Secrets Operator reads the app secrets from."
  value       = module.confident_ai.key_vault_uri
}

output "code_executor_function_url" {
  description = "Code executor Function base URL."
  value       = module.confident_ai.code_executor_function_url
}

output "database_url" {
  description = "Store as the DATABASE-URL secret in Key Vault."
  value       = module.confident_ai.database_url
  sensitive   = true
}

output "storage_connection_string" {
  description = "Store as the AZURE-STORAGE-CONNECTION-STRING secret in Key Vault."
  value       = module.confident_ai.storage_connection_string
  sensitive   = true
}

output "redis_url" {
  description = "Store as the REDIS-URL secret in Key Vault."
  value       = module.confident_ai.redis_url
  sensitive   = true
}
