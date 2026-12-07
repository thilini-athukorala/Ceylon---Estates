data "azurerm_resource_group" "existing" {
  name = var.resource_group_name
}

data "azurerm_container_registry" "existing" {
  name                = var.acr_name
  resource_group_name = var.resource_group_name
}

data "azurerm_user_assigned_identity" "acr_pull" {
  name                = var.acr_identity_name
  resource_group_name = var.resource_group_name
}

resource "azurerm_virtual_network" "app" {
  name                = "vnet-ceylon-estates"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name
  address_space       = ["10.40.0.0/16"]
  tags                = { application = "ceylon-estates", managed_by = "terraform" }
}

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = data.azurerm_resource_group.existing.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = ["10.40.1.0/24"]
}

resource "azurerm_network_security_group" "app" {
  name                = "nsg-ceylon-estates-vm"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name
  tags                = { application = "ceylon-estates", managed_by = "terraform" }
}

resource "azurerm_network_security_rule" "ssh" {
  name                        = "Allow-SSH-From-Operator"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = var.ssh_source_cidr
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.existing.name
  network_security_group_name = azurerm_network_security_group.app.name
}

resource "azurerm_network_security_rule" "http" {
  name                        = "Allow-HTTP"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "Internet"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.existing.name
  network_security_group_name = azurerm_network_security_group.app.name
}

resource "azurerm_public_ip" "app" {
  name                = "pip-ceylon-estates-vm"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = { application = "ceylon-estates", managed_by = "terraform" }
}

resource "azurerm_network_interface" "app" {
  name                = "nic-ceylon-estates-vm"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name

  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.app.id
  }

  tags = { application = "ceylon-estates", managed_by = "terraform" }
}

resource "azurerm_network_interface_security_group_association" "app" {
  network_interface_id      = azurerm_network_interface.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

resource "azurerm_linux_virtual_machine" "app" {
  name                            = var.vm_name
  computer_name                   = var.vm_name
  location                        = var.location
  resource_group_name             = data.azurerm_resource_group.existing.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.app.id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [data.azurerm_user_assigned_identity.acr_pull.id]
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  tags = { application = "ceylon-estates", managed_by = "terraform" }
}
