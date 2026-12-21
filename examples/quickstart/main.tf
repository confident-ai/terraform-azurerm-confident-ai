resource "random_string" "suffix" {
  length  = 4
  lower   = true
  upper   = false
  numeric = false
  special = false
}

locals {
  name = "confident-quickstart-${random_string.suffix.result}"
}

resource "azurerm_resource_group" "this" {
  name     = "${local.name}-rg"
  location = var.location
}

resource "azurerm_virtual_network" "this" {
  name                = "${local.name}-vnet"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = ["10.42.0.0/16"]
}

resource "azurerm_subnet" "aks" {
  name                 = "aks"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = ["10.42.0.0/20"]
}

resource "azurerm_subnet" "postgres" {
  name                 = "postgres"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = ["10.42.16.0/24"]

  delegation {
    name = "postgres"

    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

module "confident_ai" {
  source = "../../"

  confident_resource_group_name = azurerm_resource_group.this.name
  confident_azure_region        = var.location
  confident_virtual_network_id  = azurerm_virtual_network.this.id
  confident_aks_subnet_id       = azurerm_subnet.aks.id
  confident_database_subnet_id  = azurerm_subnet.postgres.id

  confident_application_name = "confident${random_string.suffix.result}"
  confident_application_code = "c${random_string.suffix.result}"
  confident_environment      = "quickstart"
  confident_environment_code = "q"

  confident_public_aks          = true
  confident_public_access_cidrs = var.public_access_cidrs

  confident_node_group_min_size      = 1
  confident_node_group_desired_size  = 2
  confident_psql_high_availability   = false
  confident_storage_replication_type = "LRS"

  confident_code_executor_enabled = false
}
