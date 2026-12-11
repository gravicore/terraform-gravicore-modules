output "nat_gateway_id" {
  description = "NAT gateway ID. Pass to the vnet module's nat_gateway_id."
  value       = try(azurerm_nat_gateway.default[0].id, null)
}

output "public_ip_id" {
  description = "ID of the egress public IP."
  value       = local.create_pip ? azurerm_public_ip.default[0].id : var.existing_public_ip_id
}

output "public_ip_address" {
  description = "Egress IP address when the module created it; null for a bring-your-own IP."
  value       = try(azurerm_public_ip.default[0].ip_address, null)
}
