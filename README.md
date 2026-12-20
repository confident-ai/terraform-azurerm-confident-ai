# Confident AI on Azure: Terraform

Terraform module that stands up the cloud infrastructure for a self-hosted [Confident AI](https://confident-ai.com) deployment on Azure, ready for the `confident-ai` Helm chart. It creates an AKS cluster, a PostgreSQL Flexible Server, a Storage account with the app's Blob containers, and optionally an Azure Function code executor, Key Vault and Azure Managed Redis. On Azure the app reaches Blob storage with a **connection string** (no OIDC).

> Registry: `confident-ai/confident-ai/azurerm` · deploys into an **existing resource group + VNet** (it never creates them).

## Architecture

![Confident AI on Azure](https://raw.githubusercontent.com/confident-ai/terraform-azurerm-confident-ai/main/public/architecture.png)

Into a resource group and VNet you already have, this module provisions:

- **AKS**: a private cluster with a worker node pool (OIDC issuer + Workload Identity enabled). Make it public with `confident_public_aks` and limit who reaches the API server with `confident_public_access_cidrs`.
- **Azure Database for PostgreSQL Flexible Server**: VNet-integrated (private), the app's primary database.
- **Azure Storage**: a Storage account with Blob containers for test cases, payloads, exports and ingestion (plus ClickHouse backups when enabled). A lifecycle rule deletes leftover ingestion blobs after `confident_ingestion_container_expiration_days`.
- **App identity**: Blob access via the storage **connection string** (a sensitive output), not workload identity.
- **Code executor** _(optional, on by default)_: an Azure Function (container image from ACR) for code-based metrics.
- **Key Vault** _(optional)_: a vault + a managed identity for the External Secrets Operator.
- **Azure Managed Redis** _(optional)_: managed Redis (behind a private endpoint) instead of the in-cluster one, with `NoEviction` and no clustering.
- **Deletion locks** _(optional)_: `CanNotDelete` locks on PostgreSQL, the Storage account, Key Vault and Managed Redis.

ClickHouse and Redis run inside the cluster by default (the Helm chart installs them). Cluster add-ons (ingress controller, cert-manager, External Secrets Operator) are environment choices and are **not** installed here, the module builds infrastructure only; the Helm chart deploys the application.

## Prerequisites

- `terraform` ≥ 1.5, the `az` CLI, `kubectl`, and `helm` ≥ 3.8.
- `az login`, plus the subscription set for the provider: `export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)`.
- The `azurerm` provider 4.53 or later in the 4.x line.
- An **existing resource group and VNet** with a subnet for AKS and a **separate subnet delegated** to `Microsoft.DBforPostgreSQL/flexibleServers`. Need to create them? The [quickstart example](./examples/quickstart) does, or see [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/azure).
- Rights to create role assignments on the AKS subnet: the cluster identity gets _Network Contributor_ there.

## Usage

```hcl
provider "azurerm" {
  features {}
}

module "confident_ai" {
  source  = "confident-ai/confident-ai/azurerm"
  version = "~> 0.2"

  confident_resource_group_name = "confident-prod-rg"
  confident_azure_region        = "centralus"

  confident_virtual_network_id = "/subscriptions/.../virtualNetworks/confident-prod-vnet"
  confident_aks_subnet_id      = "/subscriptions/.../subnets/aks"
  confident_database_subnet_id = "/subscriptions/.../subnets/postgres"

  confident_environment      = "prod"
  confident_environment_code = "p"

  confident_public_aks          = true
  confident_public_access_cidrs = ["203.0.113.0/24"]

  confident_acr_login_server = "acme.azurecr.io"
}
```

```bash
terraform init
terraform apply
eval "$(terraform output -raw configure_kubectl)"
```

## Examples

- [`examples/quickstart`](./examples/quickstart): creates its own resource group and network, then the smallest working install.
- [`examples/complete`](./examples/complete): every feature on, in an existing network, with secrets in Key Vault.

## Deploying the application

This module is infrastructure only. `helm_values` is a YAML document with every chart value the module knows and no secret values. Write it to a file and pass it to Helm before your own values:

```bash
terraform output -raw helm_values > azure-values.yaml

helm install confident-ai oci://<chart registry>/confident-ai \
  -n confident-ai --create-namespace \
  -f azure-values.yaml \
  -f your-values.yaml \
  --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)" \
  --set-string secrets.data.AZURE_STORAGE_CONNECTION_STRING="$(terraform output -raw storage_connection_string)"
```

What `helm_values` sets:

| Chart value                                                              | From                                                    |
| ------------------------------------------------------------------------ | ------------------------------------------------------- |
| `config.cloudProvider: AZURE`, `config.isAzureEnvironment: true`         | always                                                  |
| `storage.testCasesBucket` / `payloadsBucket` / `exportsBucket` / `ingestionBucket` | the Blob container names                      |
| `storage.azure.storageAccountName`                                       | the Storage account                                     |
| `codeExecutor.provider: AZURE_FUNCTIONS`, `codeExecutor.azure.functionUrl` | the Function URL with `/api/execute`, when enabled    |
| `redis.internal: false`                                                  | when `confident_managed_redis_enabled`                  |
| `secrets.externalSecrets` (`azurekv`, `createStore`, `vaultUrl`, `tenantId`) | when `confident_create_key_vault`                   |
| `clickhouse.backup` (`provider: azure`, `azure.container`)               | when `confident_clickhouse_backup_container_enabled`    |

What you still provide, because it is secret:

| Secret                                         | Where it comes from                                                                       |
| ---------------------------------------------- | ----------------------------------------------------------------------------------------- |
| `secrets.data.DATABASE_URL`                    | `terraform output -raw database_url`                                                      |
| `secrets.data.AZURE_STORAGE_CONNECTION_STRING` | `terraform output -raw storage_connection_string`                                         |
| `redis.externalUrl` (managed Redis)            | `terraform output -raw redis_url`                                                         |
| the code executor function key                 | `az functionapp keys list -g <rg> -n <name>-codesandbox --query functionKeys.default -o tsv` |

With Key Vault on, store these in the vault instead (dashed names such as `DATABASE-URL` and `REDIS-URL` become the underscore form); [`examples/complete`](./examples/complete) walks through it. Full walkthrough (secrets, ingress, managed Redis, code executor): [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/azure).

## Upgrading from 0.1.x to 0.2.0

Every 0.1.x input keeps its name, type and default, and `terraform plan` replaces nothing that holds data. Bump `version = "~> 0.2"`, run `terraform init -upgrade`, read the plan, then apply. Expect:

- **New, created**: the `exports` and `ingestion` Blob containers and the Storage account's lifecycle policy. If something else already manages that account's lifecycle policy, the apply stops with "already exists"; import it, or set `confident_ingestion_container_expiration_days = null` and add the rule to your own policy.
- **Updated in place**: managed Redis switches to `NoEviction` (writes fail instead of keys being evicted when memory is full); the code executor Function accepts HTTPS only.
- **Replaced, harmlessly**: the AKS identity's _Network Contributor_ role assignment moves from the identity itself, where it granted nothing, to the AKS subnet. The new one is created before the old one is removed. Your account needs rights to assign roles on that subnet.
- **Unchanged until you opt in**: the public API server stays open unless you set `confident_public_access_cidrs`; deletion locks stay off unless you set `confident_deletion_locks_enabled`.
- **Managed Redis clustering**: new instances are created with `NoCluster`, which the app's standalone Redis client needs. An instance created by 0.1.x keeps its `OSSCluster` policy, because changing it recreates the Redis database and drops its data; plans show a warning. To switch, in a maintenance window, run `terraform apply -replace='module.confident_ai.module.storage.azurerm_managed_redis.this[0]'` and update `redis.externalUrl` with the new `redis_url`. Instances of 25 GB or less support `NoCluster`.
- **Provider**: the module now requires `azurerm` `>= 4.53, < 5.0`. Earlier 4.x releases never supported its Managed Redis settings, and 5.x is not supported yet.
- **`helm_values`** is still a string, now built with `yamlencode` and covering everything above. If you pasted it into a values file, regenerate that file.

## Notes

- **Connection-string auth for Blob (no OIDC)**: the app uses `AZURE_STORAGE_CONNECTION_STRING`. AKS still has Workload Identity enabled as an optional capability (e.g. for ESO + Key Vault).
- **PostgreSQL Flexible Server** is private via the delegated subnet + a private DNS zone the module creates and links to your VNet.
- **Ingestion container**: the app stages incoming trace payloads there and deletes them once stored. The lifecycle rule removes leftovers (failed or superseded batches), along with their old versions and snapshots, since blob versioning is on.
- **Code executor** is an Azure Function running your container image from ACR; set `confident_code_executor_enabled = false` to skip it.
- **Key Vault**, when enabled, creates the vault + a managed identity with _Key Vault Secrets User_, but not the federated credential, see [`examples/complete`](./examples/complete) for the extra `az` step that finishes the Workload Identity link.
- **Azure Managed Redis** uses the newer Redis-Enterprise-based service (SKUs like `Balanced_B0`) behind a private endpoint, and outputs `redis_url` as `rediss://…:10000` (TLS + key).
- **Deletion locks** (`confident_deletion_locks_enabled`) are scoped by resource name, so a plan that would replace PostgreSQL, the Storage account, Key Vault or Redis fails at apply instead of deleting it. `terraform destroy` removes the locks first.
- The database password is generated and exposed only through the sensitive `database_url` output.

<!-- BEGIN_TF_DOCS -->
### Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5 |
| azurerm | >= 4.53, < 5.0 |
| random | >= 3.5 |

### Providers

No providers.

### Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| aks | ./modules/aks | n/a |
| function | ./modules/function | n/a |
| storage | ./modules/storage | n/a |

### Resources

No resources.

### Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| confident_aks_subnet_id | Existing subnet for AKS nodes. | `string` | n/a | yes |
| confident_database_subnet_id | Existing subnet delegated to Microsoft.DBforPostgreSQL/flexibleServers. | `string` | n/a | yes |
| confident_resource_group_name | Existing resource group. | `string` | n/a | yes |
| confident_virtual_network_id | Existing VNet ID (for the PostgreSQL private DNS link). | `string` | n/a | yes |
| confident_acr_admin_password | ACR admin password for pulling the code sandbox image. | `string` | `""` | no |
| confident_acr_admin_username | ACR admin username for pulling the code sandbox image. Empty leaves registry credentials unset. | `string` | `""` | no |
| confident_acr_login_server | ACR login server (e.g. myregistry.azurecr.io). Required when confident_code_executor_enabled=true. | `string` | `""` | no |
| confident_aks_admin_group_object_ids | Entra ID group object IDs that administer the cluster. Setting any turns on Azure RBAC for Kubernetes. | `list(string)` | `[]` | no |
| confident_application_code | Short application code used in the PostgreSQL server, worker node pool and code executor storage names. | `string` | `"cai"` | no |
| confident_application_name | Application name used in resource names; the Storage account name derives from it and must be unique across Azure. | `string` | `"confidentai"` | no |
| confident_azure_region | Azure region for the cluster and the data plane. | `string` | `"centralus"` | no |
| confident_clickhouse_backup_container | Blob container for ClickHouse backups. | `string` | `"chbackups"` | no |
| confident_clickhouse_backup_container_enabled | Create a Blob container for ClickHouse backups and wire it into helm_values. | `bool` | `false` | no |
| confident_code_executor_enabled | Create the Azure Function that runs code-based metrics. | `bool` | `true` | no |
| confident_code_executor_function_image_name | Code sandbox image repository in ACR. | `string` | `"confident-code-sandbox"` | no |
| confident_code_executor_function_image_tag | Code sandbox image tag in ACR. | `string` | `"latest"` | no |
| confident_create_key_vault | Create an empty Key Vault and a managed identity with read access for the External Secrets Operator. No secret values are written. | `bool` | `false` | no |
| confident_database_type | Database type code used in the PostgreSQL server name. | `string` | `"pos"` | no |
| confident_deletion_locks_enabled | Put a CanNotDelete management lock on PostgreSQL, the Storage account and, when created, Key Vault and Managed Redis. A plan that would replace one of them then fails at apply instead of deleting it; terraform destroy removes the locks first. | `bool` | `false` | no |
| confident_environment | Environment name used in resource names, e.g. prod. | `string` | `"stage"` | no |
| confident_environment_code | One-letter environment code used in the short resource names, e.g. p. | `string` | `"s"` | no |
| confident_exports_container | Blob container for generated CSV/JSONL exports (traces, conversations, audit logs). | `string` | `"exports"` | no |
| confident_ingestion_container | Blob container that stages incoming trace payloads before the ingestion worker stores them. | `string` | `"ingestion"` | no |
| confident_ingestion_container_expiration_days | Days after which leftover blobs in the ingestion container are deleted by the storage account's lifecycle policy. Null skips the policy, e.g. when the account's lifecycle policy is managed elsewhere. | `number` | `1` | no |
| confident_keyvault_name | Key Vault name prefix; the vault name must be unique across Azure. | `string` | `"cai"` | no |
| confident_kubernetes_version | AKS Kubernetes version. | `string` | `"1.36.2"` | no |
| confident_managed_redis_enabled | Provision Azure Managed Redis behind a private endpoint instead of the Redis the chart runs in the cluster. | `bool` | `false` | no |
| confident_node_group_desired_size | Initial worker node count. | `number` | `4` | no |
| confident_node_group_max_size | Maximum worker node count for the autoscaler. | `number` | `8` | no |
| confident_node_group_min_size | Minimum worker node count for the autoscaler. | `number` | `2` | no |
| confident_node_vm_size | VM size of the worker node pool. | `string` | `"Standard_D8s_v5"` | no |
| confident_payloads_container | Blob container for payloads. | `string` | `"payloads"` | no |
| confident_psql_backup_retention_days | Days of PostgreSQL backups to keep. | `number` | `7` | no |
| confident_psql_db_name | Name of the application database. | `string` | `"confident_db"` | no |
| confident_psql_high_availability | Run PostgreSQL zone-redundant with a standby in a second zone. | `bool` | `true` | no |
| confident_psql_password | PostgreSQL password. Leave empty to auto-generate a random one. | `string` | `""` | no |
| confident_psql_sku_name | PostgreSQL Flexible Server SKU. | `string` | `"GP_Standard_D4s_v3"` | no |
| confident_psql_storage_mb | PostgreSQL storage size in MB. | `number` | `65536` | no |
| confident_psql_username | PostgreSQL administrator login. | `string` | `"confident"` | no |
| confident_psql_version | PostgreSQL major version. | `string` | `"17"` | no |
| confident_public_access_cidrs | CIDR blocks allowed to reach the public AKS API server when confident_public_aks is true. The default leaves it open to any address; ignored for a private cluster. | `list(string)` | ```[ "0.0.0.0/0" ]``` | no |
| confident_public_aks | Expose the AKS API server publicly (needed for kubectl and helm from outside the VNet). False keeps the cluster private. | `bool` | `false` | no |
| confident_redis_high_availability | Run Managed Redis with high availability. | `bool` | `true` | no |
| confident_redis_private_endpoint_subnet_id | Subnet for the Redis private endpoint. Required when confident_managed_redis_enabled=true. | `string` | `""` | no |
| confident_redis_sku_name | Azure Managed Redis SKU (e.g. Balanced_B0, MemoryOptimized_M10). | `string` | `"Balanced_B0"` | no |
| confident_region_prefix | Region prefix used in the PostgreSQL server and worker node pool names. | `string` | `"azew"` | no |
| confident_storage_replication_type | Replication of the Storage account, e.g. ZRS or LRS. | `string` | `"ZRS"` | no |
| confident_tags | Tags applied to every resource the module creates. | `map(string)` | `{}` | no |
| confident_test_cases_container | Blob container for test cases. | `string` | `"testcases"` | no |

### Outputs

| Name | Description |
| ---- | ----------- |
| clickhouse_backup_container | Blob container for ClickHouse backups (Helm clickhouse.backup.azure.container; null unless enabled). |
| cluster_name | AKS cluster name. |
| code_executor_function_url | Helm codeExecutor.azure.functionUrl base (append /api/execute). Null when disabled. |
| configure_kubectl | Command to point kubectl at the cluster. |
| database_url | PostgreSQL connection string (Helm secrets.data.DATABASE_URL). |
| exports_container | Blob container for exports (Helm storage.exportsBucket). |
| helm_values | Helm values for everything this module provisions, as YAML with no secret values. Still set secrets.data.DATABASE_URL (database_url), secrets.data.AZURE_STORAGE_CONNECTION_STRING (storage_connection_string), the code executor function key in secrets.data when the code executor is on, and redis.externalUrl (redis_url) when managed Redis is on, or keep them in Key Vault. |
| ingestion_container | Blob container for staged trace payloads (Helm storage.ingestionBucket). |
| key_vault_uri | Helm externalSecrets.azure.vaultUrl (null unless confident_create_key_vault=true). |
| payloads_container | Blob container for payloads (Helm storage.payloadsBucket). |
| redis_url | Managed Redis URL (Helm redis.externalUrl; null unless confident_managed_redis_enabled=true). |
| storage_account_name | Storage account name (Helm storage.azure.storageAccountName). |
| storage_connection_string | Helm secrets.data.AZURE_STORAGE_CONNECTION_STRING. |
| test_cases_container | Blob container for test cases (Helm storage.testCasesBucket). |
<!-- END_TF_DOCS -->
