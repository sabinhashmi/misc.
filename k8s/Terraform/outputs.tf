output "vm_public_ip" {
  description = "Public IP of the Azure VM"
  value       = azurerm_public_ip.main.ip_address
}

output "ssh_command" {
  description = "SSH into the VM"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.main.ip_address}"
}

output "watch_setup_log" {
  description = "Stream cloud-init setup progress (run this after terraform apply)"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.main.ip_address} 'sudo tail -f /var/log/avira-setup.log'"
}

output "pilot_url" {
  description = "Avira Pilot app (Flutter web)"
  value       = "http://pilot.${azurerm_public_ip.main.ip_address}.nip.io"
}

output "supplier_url" {
  description = "Avira Supplier app (Flutter web)"
  value       = "http://supplier.${azurerm_public_ip.main.ip_address}.nip.io"
}

output "api_url" {
  description = "Avira Payment API (FastAPI)"
  value       = "http://api.${azurerm_public_ip.main.ip_address}.nip.io"
}

output "check_pods" {
  description = "Check k8s pod status on the VM"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.main.ip_address} 'sudo k3s kubectl get pods'"
}
