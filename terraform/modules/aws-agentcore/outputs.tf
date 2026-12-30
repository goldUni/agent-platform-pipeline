output "ecr_repository_url" {
  description = "URL of the ECR repository."
  value       = aws_ecr_repository.agent.repository_url
}

output "memory_id" {
  description = "ID of the Bedrock AgentCore memory resource."
  value       = aws_bedrockagentcore_memory.agent.id
}

output "agent_runtime_id" {
  description = "ID of the Bedrock AgentCore agent runtime."
  value       = aws_bedrockagentcore_agent_runtime.agent.agent_runtime_id
}

output "agent_runtime_name" {
  description = "Name of the Bedrock AgentCore agent runtime."
  value       = aws_bedrockagentcore_agent_runtime.agent.agent_runtime_name
}

output "iam_role_arn" {
  description = "ARN of the IAM role used by the agent runtime."
  value       = aws_iam_role.agent_runtime.arn
}
