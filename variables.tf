# --- Naming ---
variable "confident_application_name" {
  description = "Application name used in resource names; the Storage account name derives from it and must be unique across Azure."
  type        = string
  default     = "confidentai"
}

variable "confident_application_code" {
  description = "Short application code used in the PostgreSQL server, worker node pool and code executor storage names."
  type        = string
  default     = "cai"
}

variable "confident_environment" {
  description = "Environment name used in resource names, e.g. prod."
  type        = string
  default     = "stage"
}

variable "confident_environment_code" {
  description = "One-letter environment code used in the short resource names, e.g. p."
  type        = string
  default     = "s"
}

variable "confident_region_prefix" {
  description = "Region prefix used in the PostgreSQL server and worker node pool names."
  type        = string
  default     = "azew"
}

variable "confident_database_type" {
  description = "Database type code used in the PostgreSQL server name."
  type        = string
  default     = "pos"
}

variable "confident_tags" {
  description = "Tags applied to every resource the module creates."
  type        = map(string)
  default     = {}
}

# --- Location / RG (existing) ---
variable "confident_resource_group_name" {
  description = "Existing resource group."
  type        = string
}

variable "confident_azure_region" {
  description = "Azure region for the cluster and the data plane."
  type        = string
  default     = "centralus"
}

# --- Networking (existing VNet — never created here) ---
variable "confident_virtual_network_id" {
  description = "Existing VNet ID (for the PostgreSQL private DNS link)."
  type        = string
}

variable "confident_aks_subnet_id" {
  description = "Existing subnet for AKS nodes."
  type        = string
}

variable "confident_database_subnet_id" {
  description = "Existing subnet delegated to Microsoft.DBforPostgreSQL/flexibleServers."
  type        = string
}

# --- AKS cluster (always created) ---
variable "confident_kubernetes_version" {
  description = "AKS Kubernetes version."
  type        = string
  default     = "1.36.2"
}

variable "confident_public_aks" {
  description = "Expose the AKS API server publicly (needed for kubectl and helm from outside the VNet). False keeps the cluster private."
  type        = bool
  default     = false
}

variable "confident_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public AKS API server when confident_public_aks is true. The default leaves it open to any address; ignored for a private cluster."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.confident_public_access_cidrs) > 0 && alltrue([for cidr in var.confident_public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "confident_public_access_cidrs must list at least one valid CIDR block, e.g. 203.0.113.0/24."
  }
}

variable "confident_aks_admin_group_object_ids" {
  description = "Entra ID group object IDs that administer the cluster. Setting any turns on Azure RBAC for Kubernetes."
  type        = list(string)
  default     = []
}

variable "confident_node_vm_size" {
  description = "VM size of the worker node pool."
  type        = string
  default     = "Standard_D8s_v5"
}

variable "confident_node_group_min_size" {
  description = "Minimum worker node count for the autoscaler."
  type        = number
  default     = 2
}

variable "confident_node_group_max_size" {
  description = "Maximum worker node count for the autoscaler."
  type        = number
  default     = 8
}

variable "confident_node_group_desired_size" {
  description = "Initial worker node count."
  type        = number
  default     = 4
}

# --- Data plane — PostgreSQL ---
variable "confident_psql_version" {
  description = "PostgreSQL major version."
  type        = string
  default     = "17"
}

variable "confident_psql_sku_name" {
  description = "PostgreSQL Flexible Server SKU."
  type        = string
  default     = "GP_Standard_D4s_v3"
}

variable "confident_psql_storage_mb" {
  description = "PostgreSQL storage size in MB."
  type        = number
  default     = 65536
}

variable "confident_psql_db_name" {
  description = "Name of the application database."
  type        = string
  default     = "confident_db"
}

variable "confident_psql_username" {
  description = "PostgreSQL administrator login."
  type        = string
  default     = "confident"
}

variable "confident_psql_password" {
  description = "PostgreSQL password. Leave empty to auto-generate a random one."
  type        = string
  default     = ""
  sensitive   = true
}

variable "confident_psql_backup_retention_days" {
  description = "Days of PostgreSQL backups to keep."
  type        = number
  default     = 7
}

variable "confident_psql_high_availability" {
  description = "Run PostgreSQL zone-redundant with a standby in a second zone."
  type        = bool
  default     = true
}

# --- Data plane — object storage ---
variable "confident_storage_replication_type" {
  description = "Replication of the Storage account, e.g. ZRS or LRS."
  type        = string
  default     = "ZRS"
}

variable "confident_test_cases_container" {
  description = "Blob container for test cases."
  type        = string
  default     = "testcases"
}

variable "confident_payloads_container" {
  description = "Blob container for payloads."
  type        = string
  default     = "payloads"
}

variable "confident_exports_container" {
  description = "Blob container for generated CSV/JSONL exports (traces, conversations, audit logs)."
  type        = string
  default     = "exports"
}

variable "confident_ingestion_container" {
  description = "Blob container that stages incoming trace payloads before the ingestion worker stores them."
  type        = string
  default     = "ingestion"
}

variable "confident_ingestion_container_expiration_days" {
  description = "Days after which leftover blobs in the ingestion container are deleted by the storage account's lifecycle policy. Null skips the policy, e.g. when the account's lifecycle policy is managed elsewhere."
  type        = number
  default     = 1

  validation {
    condition     = var.confident_ingestion_container_expiration_days == null ? true : var.confident_ingestion_container_expiration_days >= 1 && floor(var.confident_ingestion_container_expiration_days) == var.confident_ingestion_container_expiration_days
    error_message = "confident_ingestion_container_expiration_days must be a whole number of days, 1 or more, or null."
  }
}

variable "confident_clickhouse_backup_container_enabled" {
  description = "Create a Blob container for ClickHouse backups and wire it into helm_values."
  type        = bool
  default     = false
}

variable "confident_clickhouse_backup_container" {
  description = "Blob container for ClickHouse backups."
  type        = string
  default     = "chbackups"
}

# --- Code executor (Azure Function) — created by default ---
variable "confident_code_executor_enabled" {
  description = "Create the Azure Function that runs code-based metrics."
  type        = bool
  default     = true
}

variable "confident_acr_login_server" {
  description = "ACR login server (e.g. myregistry.azurecr.io). Required when confident_code_executor_enabled=true."
  type        = string
  default     = ""
}

variable "confident_code_executor_function_image_name" {
  description = "Code sandbox image repository in ACR."
  type        = string
  default     = "confident-code-sandbox"
}

variable "confident_code_executor_function_image_tag" {
  description = "Code sandbox image tag in ACR."
  type        = string
  default     = "latest"
}

variable "confident_acr_admin_username" {
  description = "ACR admin username for pulling the code sandbox image. Empty leaves registry credentials unset."
  type        = string
  default     = ""
}

variable "confident_acr_admin_password" {
  description = "ACR admin password for pulling the code sandbox image."
  type        = string
  default     = ""
  sensitive   = true
}

# --- Optional secret store (Key Vault) ---
variable "confident_create_key_vault" {
  description = "Create an empty Key Vault and a managed identity with read access for the External Secrets Operator. No secret values are written."
  type        = bool
  default     = false
}

variable "confident_keyvault_name" {
  description = "Key Vault name prefix; the vault name must be unique across Azure."
  type        = string
  default     = "cai"
}

# --- Optional Azure Managed Redis ---
variable "confident_managed_redis_enabled" {
  description = "Provision Azure Managed Redis behind a private endpoint instead of the Redis the chart runs in the cluster."
  type        = bool
  default     = false
}

variable "confident_redis_sku_name" {
  description = "Azure Managed Redis SKU (e.g. Balanced_B0, MemoryOptimized_M10)."
  type        = string
  default     = "Balanced_B0"
}

variable "confident_redis_high_availability" {
  description = "Run Managed Redis with high availability."
  type        = bool
  default     = true
}

variable "confident_redis_private_endpoint_subnet_id" {
  description = "Subnet for the Redis private endpoint. Required when confident_managed_redis_enabled=true."
  type        = string
  default     = ""
}

# --- Optional deletion locks on the data stores ---
variable "confident_deletion_locks_enabled" {
  description = "Put a CanNotDelete management lock on PostgreSQL, the Storage account and, when created, Key Vault and Managed Redis. A plan that would replace one of them then fails at apply instead of deleting it; terraform destroy removes the locks first."
  type        = bool
  default     = false
}
