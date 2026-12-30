# TODO: Implement GCP Vertex AI agent deployment
# This module must expose the same output contract as aws-agentcore.

output "container_image_url" {
  description = "URL of the container image in Artifact Registry."
  value       = "" # TODO: google_artifact_registry_repository URL
}

output "memory_id" {
  description = "ID of the Vertex AI memory resource."
  value       = "" # TODO: Vertex AI memory resource ID
}

output "agent_runtime_id" {
  description = "ID of the Vertex AI agent runtime."
  value       = "" # TODO: Vertex AI agent runtime ID
}

output "agent_runtime_name" {
  description = "Name of the Vertex AI agent runtime."
  value       = "" # TODO: Vertex AI agent runtime name
}

output "service_account_email" {
  description = "Email of the service account used by the agent runtime."
  value       = "" # TODO: google_service_account email
}
