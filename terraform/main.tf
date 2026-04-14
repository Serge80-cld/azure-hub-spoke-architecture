resource "azurerm_resource_group" "rg" {
  name     = "rg-hybrid-hubspoke"
  location = var.location
  tags     = var.tags
}

# -------------------------
# HUB VNET
# -------------------------
resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.0.0.0/16"]
  tags                = var.tags
}

resource "azurerm_subnet" "hub_firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.0.0/24"]
}

resource "azurerm_subnet" "hub_management" {
  name                 = "management"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.2.0/24"]
}
# -------------------------
# SPOKE APP
# -------------------------
resource "azurerm_virtual_network" "spoke_app" {
  name                = "vnet-spoke-app"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.1.0.0/16"]
  tags                = var.tags
}

resource "azurerm_subnet" "spoke_app_frontend" {
  name                 = "frontend"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.spoke_app.name
  address_prefixes     = ["10.1.0.0/24"]
}

resource "azurerm_subnet" "spoke_app_backend" {
  name                 = "backend"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.spoke_app.name
  address_prefixes     = ["10.1.1.0/24"]
}
# -------------------------
# PEERING HUB <-> SPOKE APP
# -------------------------

resource "azurerm_virtual_network_peering" "hub_to_app" {
  name                      = "hub-to-app"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.spoke_app.id

  allow_forwarded_traffic = true
  allow_gateway_transit   = true
}

resource "azurerm_virtual_network_peering" "app_to_hub" {
  name                      = "app-to-hub"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.spoke_app.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id

  allow_forwarded_traffic = true
  use_remote_gateways     = true
}
# -------------------------
# SPOKE DATA
# -------------------------
resource "azurerm_virtual_network" "spoke_data" {
  name                = "vnet-spoke-data"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.2.0.0/16"]
  tags                = var.tags
}

resource "azurerm_subnet" "spoke_data_data" {
  name                 = "data"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.spoke_data.name
  address_prefixes     = ["10.2.0.0/24"]
}

resource "azurerm_subnet" "spoke_data_pe" {
  name                 = "private-endpoints"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.spoke_data.name
  address_prefixes     = ["10.2.1.0/24"]
}
# -------------------------
# PEERING HUB <-> SPOKE DATA
# -------------------------

resource "azurerm_virtual_network_peering" "hub_to_data" {
  name                      = "hub-to-data"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.spoke_data.id

  allow_forwarded_traffic = true
  allow_gateway_transit   = true
}

resource "azurerm_virtual_network_peering" "data_to_hub" {
  name                      = "data-to-hub"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.spoke_data.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id

  allow_forwarded_traffic = true
  use_remote_gateways     = true
}
# -------------------------
# PUBLIC IP BASTION
# -------------------------
resource "azurerm_public_ip" "bastion_pip" {
  name                = "pip-bastion-hub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# -------------------------
# BASTION
# -------------------------
resource "azurerm_bastion_host" "bastion" {
  name                = "bastion-hub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = azurerm_subnet.hub_management.id
    public_ip_address_id = azurerm_public_ip.bastion_pip.id
  }

  tags = var.tags
}
# -------------------------
# PUBLIC IP FIREWALL
# -------------------------
resource "azurerm_public_ip" "firewall_pip" {
  name                = "pip-firewall-hub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}
# -------------------------
# AZURE FIREWALL
# -------------------------
resource "azurerm_firewall" "firewall" {
  name                = "fw-hub"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"

  ip_configuration {
    name                 = "fw-ipconfig"
    subnet_id            = azurerm_subnet.hub_firewall.id
    public_ip_address_id = azurerm_public_ip.firewall_pip.id
  }

  tags = var.tags
}
# -------------------------
# STORAGE ACCOUNT (SPOKE DATA)
# -------------------------
resource "random_string" "storage_suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_storage_account" "data" {
  name                     = "st${random_string.storage_suffix.result}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"



  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  tags = var.tags
}
# -------------------------
# PRIVATE ENDPOINT STORAGE
# -------------------------
resource "azurerm_private_endpoint" "pe_storage" {
  name                = "pe-storage-data"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  subnet_id           = azurerm_subnet.spoke_data_pe.id

  private_service_connection {
    name                           = "pe-storage-connection"
    private_connection_resource_id = azurerm_storage_account.data.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  tags = var.tags
}
# -------------------------
# PRIVATE DNS ZONE BLOB
# -------------------------
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "blob_link_spoke_data" {
  name                  = "blob-link-spoke-data"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.spoke_data.id
  registration_enabled  = false
}
resource "azurerm_private_dns_a_record" "blob_record" {
  name                = azurerm_storage_account.data.name
  zone_name           = azurerm_private_dns_zone.blob.name
  resource_group_name = azurerm_resource_group.rg.name
  ttl                 = 300
  records             = [azurerm_private_endpoint.pe_storage.private_service_connection[0].private_ip_address]
}
# -------------------------
# KEY VAULT (SPOKE DATA)
# -------------------------
resource "azurerm_key_vault" "kv" {
  name                = "kv-${random_string.storage_suffix.result}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  soft_delete_retention_days = 7
  purge_protection_enabled   = false

  enable_rbac_authorization = true

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }

  tags = var.tags
}

data "azurerm_client_config" "current" {}
# -------------------------
# PRIVATE ENDPOINT KEY VAULT
# -------------------------
resource "azurerm_private_endpoint" "pe_kv" {
  name                = "pe-kv-data"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  subnet_id           = azurerm_subnet.spoke_data_pe.id

  private_service_connection {
    name                           = "pe-kv-connection"
    private_connection_resource_id = azurerm_key_vault.kv.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  tags = var.tags
}
# -------------------------
# PRIVATE DNS ZONE KEY VAULT
# -------------------------
resource "azurerm_private_dns_zone" "kv" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "kv_link_spoke_data" {
  name                  = "kv-link-spoke-data"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.kv.name
  virtual_network_id    = azurerm_virtual_network.spoke_data.id
  registration_enabled  = false
}
resource "azurerm_private_dns_a_record" "kv_record" {
  name                = azurerm_key_vault.kv.name
  zone_name           = azurerm_private_dns_zone.kv.name
  resource_group_name = azurerm_resource_group.rg.name
  ttl                 = 300
  records             = [azurerm_private_endpoint.pe_kv.private_service_connection[0].private_ip_address]
}
# -------------------------
# UDR HUB -> ON-PREM
# -------------------------
resource "azurerm_route_table" "hub_to_onprem" {
  name                = "rt-hub-to-onprem"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  route {
    name                   = "route-to-onprem"
    address_prefix         = "192.168.0.0/16"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = azurerm_firewall.firewall.ip_configuration[0].private_ip_address
  }

  tags = var.tags
}

resource "azurerm_subnet_route_table_association" "hub_management_rta" {
  subnet_id      = azurerm_subnet.hub_management.id
  route_table_id = azurerm_route_table.hub_to_onprem.id
}
# -------------------------
# UDR SPOKES -> ON-PREM (via HUB)
# -------------------------
resource "azurerm_route_table" "spokes_to_onprem" {
  name                = "rt-spokes-to-onprem"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  route {
    name           = "route-to-onprem"
    address_prefix = "192.168.0.0/16"
    next_hop_type  = "VirtualNetworkGateway"
  }

  tags = var.tags
}

resource "azurerm_subnet_route_table_association" "spoke_app_frontend_rta" {
  subnet_id      = azurerm_subnet.spoke_app_frontend.id
  route_table_id = azurerm_route_table.spokes_to_onprem.id
}

resource "azurerm_subnet_route_table_association" "spoke_app_backend_rta" {
  subnet_id      = azurerm_subnet.spoke_app_backend.id
  route_table_id = azurerm_route_table.spokes_to_onprem.id
}

resource "azurerm_subnet_route_table_association" "spoke_data_data_rta" {
  subnet_id      = azurerm_subnet.spoke_data_data.id
  route_table_id = azurerm_route_table.spokes_to_onprem.id
}
