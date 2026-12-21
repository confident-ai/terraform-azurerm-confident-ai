# Complete

A production-shaped Confident AI install on Azure that turns on everything the module offers, inside a resource group and VNet you already run:

- a public AKS API server limited to `public_access_cidrs`, with Entra ID admin groups
- zone-redundant PostgreSQL with 35 days of backups
- the test cases, payloads, exports, ingestion and ClickHouse backup containers, with ingestion blobs expiring after a day
- the code executor Function, pulling the sandbox image from your ACR
- Key Vault plus a managed identity for the External Secrets Operator
- Azure Managed Redis behind a private endpoint, with `NoEviction` and no clustering
- `CanNotDelete` locks on PostgreSQL, the Storage account, Key Vault and Redis

## Before you start

You need, in one region:

- a resource group and a VNet
- a subnet for AKS, a subnet delegated to `Microsoft.DBforPostgreSQL/flexibleServers`, and a subnet for private endpoints
- an ACR with the code sandbox image pushed to it
- rights to create role assignments on the AKS subnet (the cluster identity gets Network Contributor there)

## Run it

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

cat > complete.auto.tfvars <<'VARS'
resource_group_name        = "confident-prod-rg"
location                   = "centralus"
virtual_network_id         = "/subscriptions/<sub>/resourceGroups/confident-prod-rg/providers/Microsoft.Network/virtualNetworks/confident-prod-vnet"
aks_subnet_id              = "/subscriptions/<sub>/resourceGroups/confident-prod-rg/providers/Microsoft.Network/virtualNetworks/confident-prod-vnet/subnets/aks"
database_subnet_id         = "/subscriptions/<sub>/resourceGroups/confident-prod-rg/providers/Microsoft.Network/virtualNetworks/confident-prod-vnet/subnets/postgres"
private_endpoint_subnet_id = "/subscriptions/<sub>/resourceGroups/confident-prod-rg/providers/Microsoft.Network/virtualNetworks/confident-prod-vnet/subnets/endpoints"
public_access_cidrs        = ["203.0.113.0/24"]
acr_login_server           = "acme.azurecr.io"
code_sandbox_image_tag     = "2.0.0"
application_name           = "acmeconfident"
keyvault_name              = "acmecai"
VARS

terraform init
terraform apply
eval "$(terraform output -raw configure_kubectl)"
```

The Storage account, PostgreSQL server and Key Vault names must be unique across Azure; `application_name`, `application_code` and `keyvault_name` set them.

## Put the secrets in Key Vault

`helm_values` points the chart at Key Vault through the External Secrets Operator, which turns dashed secret names into the environment variable names the app reads (`DATABASE-URL` becomes `DATABASE_URL`). Store what Terraform created, plus the secrets only you have:

```bash
VAULT=$(terraform output -raw key_vault_uri | sed -E 's#https://([^.]+).*#\1#')

az keyvault secret set --vault-name "$VAULT" --name DATABASE-URL --value "$(terraform output -raw database_url)"
az keyvault secret set --vault-name "$VAULT" --name AZURE-STORAGE-CONNECTION-STRING --value "$(terraform output -raw storage_connection_string)"
az keyvault secret set --vault-name "$VAULT" --name REDIS-URL --value "$(terraform output -raw redis_url)"
```

Add the code executor function key (`az functionapp keys list -g confident-prod-rg -n acmeconfident-prod-codesandbox --query functionKeys.default -o tsv`) under the secret name the chart documents for it, then the license key, `BETTER-AUTH-SECRET` and the rest the same way. Your own account needs a data-plane role on the vault (for example _Key Vault Secrets Officer_) to write them.

## Connect the External Secrets Operator

The module creates the managed identity `<application_name>-prod-eso-identity` with _Key Vault Secrets User_ on the vault. Federate it with the ServiceAccount the chart's secret store uses (`external-secrets-sa` in the release namespace by default):

```bash
ISSUER=$(az aks show -g confident-prod-rg -n acmeconfident-prod-aks --query oidcIssuerProfile.issuerUrl -o tsv)
CLIENT_ID=$(az identity show -g confident-prod-rg -n acmeconfident-prod-eso-identity --query clientId -o tsv)

az identity federated-credential create -g confident-prod-rg --identity-name acmeconfident-prod-eso-identity \
  --name confident-ai-eso --issuer "$ISSUER" --subject system:serviceaccount:confident-ai:external-secrets-sa

kubectl create namespace confident-ai
kubectl -n confident-ai create serviceaccount external-secrets-sa
kubectl -n confident-ai annotate serviceaccount external-secrets-sa azure.workload.identity/client-id="$CLIENT_ID"
```

## Install the chart

```bash
terraform output -raw helm_values > azure-values.yaml
helm install confident-ai oci://<chart registry>/confident-ai -n confident-ai -f azure-values.yaml -f your-values.yaml
```

## Deletion locks

With `confident_deletion_locks_enabled = true`, Azure refuses to delete the data stores, so a plan that would replace one fails at apply instead of losing data. `terraform destroy` removes the locks before the resources. To delete a store any other way, set the input to `false` and apply first.

## Use the published module

Outside this repository, replace `source = "../../"` with:

```hcl
source  = "confident-ai/confident-ai/azurerm"
version = "~> 0.3"
```
