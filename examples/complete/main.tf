module "confident_ai" {
  source = "../../"

  confident_resource_group_name = var.resource_group_name
  confident_azure_region        = var.location
  confident_virtual_network_id  = var.virtual_network_id
  confident_aks_subnet_id       = var.aks_subnet_id
  confident_database_subnet_id  = var.database_subnet_id

  confident_application_name = var.application_name
  confident_application_code = var.application_code
  confident_environment      = "prod"
  confident_environment_code = "p"
  confident_tags = {
    product     = "confident-ai"
    environment = "prod"
  }

  confident_public_aks                 = true
  confident_public_access_cidrs        = var.public_access_cidrs
  confident_aks_admin_group_object_ids = var.aks_admin_group_object_ids
  confident_node_vm_size               = "Standard_D8s_v5"
  confident_node_group_min_size        = 3
  confident_node_group_desired_size    = 4
  confident_node_group_max_size        = 10

  confident_psql_sku_name              = "GP_Standard_D4s_v3"
  confident_psql_storage_mb            = 131072
  confident_psql_backup_retention_days = 35
  confident_psql_high_availability     = true

  confident_storage_replication_type            = "ZRS"
  confident_ingestion_container_expiration_days = 1
  confident_clickhouse_backup_container_enabled = true

  confident_code_executor_enabled            = true
  confident_acr_login_server                 = var.acr_login_server
  confident_code_executor_function_image_tag = var.code_sandbox_image_tag

  confident_create_key_vault = true
  confident_keyvault_name    = var.keyvault_name

  confident_managed_redis_enabled            = true
  confident_redis_sku_name                   = "Balanced_B5"
  confident_redis_private_endpoint_subnet_id = var.private_endpoint_subnet_id

  confident_deletion_locks_enabled = true
}
