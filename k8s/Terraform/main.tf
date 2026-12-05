# ─── Resource Group ───────────────────────────────────────────────────────────
# Azure's logical container. Everything below lives inside it.
# Destroying the resource group destroys everything in one shot — useful for cleanup.
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
}

# ─── Virtual Network (VNet) ───────────────────────────────────────────────────
# Your private network in Azure. 10.0.0.0/16 = 65,536 addresses.
# Nothing enters or leaves unless an NSG rule explicitly allows it.
resource "azurerm_virtual_network" "main" {
  name                = "avira-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# ─── Subnet ───────────────────────────────────────────────────────────────────
# Slice of the VNet. 10.0.1.0/24 = 256 addresses.
# The VM gets one private IP from this range (e.g. 10.0.1.4) automatically.
resource "azurerm_subnet" "main" {
  name                 = "avira-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.1.0/24"]
}

# ─── Network Security Group (NSG) ─────────────────────────────────────────────
# Stateful firewall attached to the subnet. Rules evaluated lowest-priority-first.
# All inbound traffic is DENIED by default — only listed ports are open.
resource "azurerm_network_security_group" "main" {
  name                = "avira-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  # SSH — VM management. Lock source_address_prefix to your IP in production.
  security_rule {
    name                       = "allow-ssh"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # HTTP — Traefik ingress serves pilot app, supplier app, and API on port 80
  security_rule {
    name                       = "allow-http"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # HTTPS — reserved for future TLS termination
  security_rule {
    name                       = "allow-https"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # k3s Kubernetes API server — needed to run `kubectl` from outside the VM
  security_rule {
    name                       = "allow-k3s-api"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "6443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# Wire the NSG to the subnet — applies rules to all resources in that subnet
resource "azurerm_subnet_network_security_group_association" "main" {
  subnet_id                 = azurerm_subnet.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}

# ─── Static Public IP ─────────────────────────────────────────────────────────
# Static = IP is allocated immediately and KNOWN before the VM is created.
# This is critical: Terraform uses the IP to pre-render the k8s ingress manifest
# so the VM boots with the correct nip.io hostnames already configured.
# Dynamic IPs are only assigned when the VM starts — too late for templating.
resource "azurerm_public_ip" "main" {
  name                = "avira-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# ─── Network Interface Card (NIC) ─────────────────────────────────────────────
# Virtual NIC attached to the VM. Holds both the private IP (from subnet) and
# the public IP (internet-facing). Traffic path:
#   Internet → Public IP → NIC → VM private IP
resource "azurerm_network_interface" "main" {
  name                = "avira-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.main.id
  }
}
