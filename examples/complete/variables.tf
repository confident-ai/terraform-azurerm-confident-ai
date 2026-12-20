variable "resource_group_name" {
  description = "Existing resource group."
  type        = string
}

variable "location" {
  description = "Azure region of the resource group and VNet."
  type        = string
}

variable "virtual_network_id" {
  description = "Existing VNet."
  type        = string
}

variable "aks_subnet_id" {
  description = "Existing subnet for the AKS nodes."
  type        = string
}

variable "database_subnet_id" {
  description = "Existing subnet delegated to Microsoft.DBforPostgreSQL/flexibleServers."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Existing subnet for the managed Redis private endpoint."
  type        = string
}

variable "public_access_cidrs" {
  description = "CIDR blocks allowed to reach the AKS API server."
  type        = list(string)
}

variable "aks_admin_group_object_ids" {
  description = "Entra ID groups that administer the cluster."
  type        = list(string)
  default     = []
}

variable "acr_login_server" {
  description = "ACR login server holding the code sandbox image, e.g. acme.azurecr.io."
  type        = string
}

variable "code_sandbox_image_tag" {
  description = "Tag of the code sandbox image in ACR."
  type        = string
}

variable "application_name" {
  description = "Name used in resource names. The Storage account name derives from it and must be unique across Azure."
  type        = string
  default     = "confidentai"
}

variable "application_code" {
  description = "Short code used in the PostgreSQL server, node pool and function storage names."
  type        = string
  default     = "cai"
}

variable "keyvault_name" {
  description = "Key Vault name prefix; must be unique across Azure."
  type        = string
  default     = "cai"
}
