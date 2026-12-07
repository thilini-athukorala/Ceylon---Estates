output "vm_name" {
  value       = azurerm_linux_virtual_machine.app.name
  description = "Name of the Ceylon Estates VM."
}

output "vm_public_ip" {
  value       = azurerm_public_ip.app.ip_address
  description = "Set CEYLON_VM_PUBLIC_IP to this value before running Ansible."
}

output "acr_login_server" {
  value       = data.azurerm_container_registry.existing.login_server
  description = "Existing ACR endpoint used by the production Compose template."
}
