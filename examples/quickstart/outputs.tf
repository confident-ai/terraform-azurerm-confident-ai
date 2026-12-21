output "configure_kubectl" {
  description = "Run this to point kubectl at the new cluster."
  value       = module.confident_ai.configure_kubectl
}

output "helm_values" {
  description = "Values for the confident-ai Helm chart."
  value       = module.confident_ai.helm_values
}

output "database_url" {
  description = "Helm secrets.data.DATABASE_URL."
  value       = module.confident_ai.database_url
  sensitive   = true
}

output "storage_connection_string" {
  description = "Helm secrets.data.AZURE_STORAGE_CONNECTION_STRING."
  value       = module.confident_ai.storage_connection_string
  sensitive   = true
}
