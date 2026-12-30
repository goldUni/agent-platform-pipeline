variable "agent_name" {
  description = "Name of the agent (underscore-safe)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]*$", var.agent_name))
    error_message = "agent_name must start with a letter and contain only lowercase letters, digits, and underscores."
  }
}

variable "environment" {
  description = "Deployment environment (dev, pr, prod)."
  type        = string
}

variable "image_uri" {
  description = "Full ECR image URI including tag (e.g. 123456789.dkr.ecr.us-east-1.amazonaws.com/my_agent:sha)."
  type        = string
}

variable "memory_ttl_days" {
  description = "Number of days to retain agent memory."
  type        = number
  default     = 30
}

variable "is_pr_environment" {
  description = "Whether this is a PR environment (enables force_delete on ECR)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
