locals {
  # templatefile() reads the cloud-init template and replaces every ${variable}
  # placeholder with the real value before sending anything to Azure.
  #
  # Key trick: azurerm_public_ip.main.ip_address is known BEFORE the VM is
  # created (because allocation_method = "Static"), so Terraform can inject the
  # real IP into the k8s ingress manifest inside the setup script.
  cloud_init = templatefile("${path.module}/templates/cloud-init.yaml", {
    vm_public_ip              = azurerm_public_ip.main.ip_address
    gitlab_namespace          = var.gitlab_namespace
    gitlab_username           = var.gitlab_username
    gitlab_token              = var.gitlab_token
    supabase_url              = var.supabase_url
    supabase_service_role_key = var.supabase_service_role_key
    trustap_api_key           = var.trustap_api_key
    trustap_webhook_secret    = var.trustap_webhook_secret
  })
}

resource "azurerm_linux_virtual_machine" "main" {
  name                            = "avira-vm"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true

  network_interface_ids = [azurerm_network_interface.main.id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"  # Standard HDD — sufficient for dev/staging
    disk_size_gb         = 30
  }

  # Ubuntu 22.04 LTS (Jammy)
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Azure requires cloud-init to be base64-encoded in the custom_data field.
  # The cloud-init script installs k3s, clones the repo, and applies all
  # k8s manifests on first boot — no manual SSH steps required.
  custom_data = base64encode(local.cloud_init)
}
