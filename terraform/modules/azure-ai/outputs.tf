# TODO: Implement Azure AI agent deployment
# This module must expose the same output contract as aws-agentcore.

output "container_registry_url" {
  description = "URL of the Azure Container Registry image."
  value       = "" # TODO: azurerm_container_registry URL
}

output "memory_id" {
  description = "ID of the Azure AI memory resource."
  value       = "" # TODO: Azure AI memory resource ID
}

output "agent_runtime_id" {
  description = "ID of the Azure AI agent runtime."
  value       = "" # TODO: Azure AI agent runtime ID
}

output "agent_runtime_name" {
  description = "Name of the Azure AI agent runtime."
  value       = "" # TODO: Azure AI agent runtime name
}

output "managed_identity_id" {
  description = "ID of the managed identity used by the agent runtime."
  value       = "" # TODO: azurerm_user_assigned_identity ID
}
