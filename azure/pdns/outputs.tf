output "private_dns_zone_ids" {
  description = "Zone IDs by key."
  value       = { for k, v in azurerm_private_dns_zone.default : k => v.id }
}

output "private_dns_zone_names" {
  description = "Zone names by key."
  value       = { for k, v in azurerm_private_dns_zone.default : k => v.name }
}

output "private_dns_a_record_fqdns" {
  description = "A record FQDNs by `<zone key>/<record key>`."
  value       = { for k, v in azurerm_private_dns_a_record.default : k => v.fqdn }
}
