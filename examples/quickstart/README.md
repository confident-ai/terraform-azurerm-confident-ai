# Quickstart

The smallest working Confident AI install on Azure. It creates everything the module expects to already exist (a resource group, a VNet, an AKS subnet and a subnet delegated to PostgreSQL Flexible Server), then calls the module with a public AKS API server, no code executor and a single-zone database.

Names get a random four-letter suffix, so the globally unique ones (Storage account, PostgreSQL server) don't collide.

## Run it

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform init
terraform apply -var 'public_access_cidrs=["203.0.113.7/32"]'   # your own IP
eval "$(terraform output -raw configure_kubectl)"
```

`public_access_cidrs` defaults to `["0.0.0.0/0"]`; pass your own address to keep the API server private to you.

## Install the chart

```bash
terraform output -raw helm_values > azure-values.yaml

helm install confident-ai oci://<chart registry>/confident-ai \
  -n confident-ai --create-namespace \
  -f azure-values.yaml \
  -f your-values.yaml \
  --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)" \
  --set-string secrets.data.AZURE_STORAGE_CONNECTION_STRING="$(terraform output -raw storage_connection_string)"
```

`your-values.yaml` holds what Terraform doesn't know: URLs, ingress, the license key and the other secrets. See the chart's `examples/azure` values.

## Use the published module

Outside this repository, replace `source = "../../"` with:

```hcl
source  = "confident-ai/confident-ai/azurerm"
version = "~> 0.2"
```

## Clean up

```bash
terraform destroy
```
