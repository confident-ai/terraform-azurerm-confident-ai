mock_provider "azurerm" {}

variables {
  confident_resource_group_name = "confident-rg"
  confident_azure_region        = "centralus"
  confident_aks_subnet_id       = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/network-rg/providers/Microsoft.Network/virtualNetworks/confident-vnet/subnets/aks"
}

run "existing_names_are_unchanged" {
  command = plan

  module {
    source = "./modules/aks"
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.name == "confidentai-stage-aks" && azurerm_kubernetes_cluster.this.dns_prefix == "confidentai-stage"
    error_message = "The cluster name or DNS prefix changed."
  }

  assert {
    condition     = azurerm_user_assigned_identity.aks.name == "confidentai-stage-aks-identity"
    error_message = "The cluster identity name changed."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.workers.name == "azewcais"
    error_message = "The worker pool name changed."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.private_cluster_enabled
    error_message = "The cluster must stay private by default."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.role_based_access_control_enabled
    error_message = "Kubernetes RBAC must stay on, as the provider default had it."
  }
}

run "network_contributor_is_scoped_to_the_aks_subnet" {
  command = plan

  module {
    source = "./modules/aks"
  }

  assert {
    condition     = azurerm_role_assignment.aks_network_contributor.scope == var.confident_aks_subnet_id
    error_message = "Network Contributor must be scoped to the AKS subnet."
  }

  assert {
    condition     = azurerm_role_assignment.aks_network_contributor.role_definition_name == "Network Contributor"
    error_message = "The role changed."
  }
}

run "private_cluster_has_no_authorized_ranges" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    confident_public_access_cidrs = ["203.0.113.0/24"]
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.api_server_access_profile) == 0
    error_message = "A private cluster must not set authorized IP ranges."
  }
}

run "public_cluster_stays_open_by_default" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    confident_public_aks = true
  }

  assert {
    condition     = !azurerm_kubernetes_cluster.this.private_cluster_enabled
    error_message = "The cluster must be public."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.api_server_access_profile) == 0
    error_message = "The default must leave the API server profile untouched for existing clusters."
  }
}

run "public_cluster_is_limited_to_the_given_cidrs" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    confident_public_aks          = true
    confident_public_access_cidrs = ["203.0.113.0/24", "198.51.100.7/32"]
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.api_server_access_profile[0].authorized_ip_ranges == toset(["203.0.113.0/24", "198.51.100.7/32"])
    error_message = "The API server must only accept the given CIDRs."
  }
}

run "public_access_cidrs_must_be_valid" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    confident_public_aks          = true
    confident_public_access_cidrs = ["not-a-cidr"]
  }

  expect_failures = [var.confident_public_access_cidrs]
}

run "public_access_cidrs_must_not_be_empty" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    confident_public_access_cidrs = []
  }

  expect_failures = [var.confident_public_access_cidrs]
}
