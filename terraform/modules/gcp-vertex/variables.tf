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
  description = "Full container image URI including tag."
  type        = string
}

variable "memory_ttl_days" {
  description = "Number of days to retain agent memory."
  type        = number
  default     = 30
}

variable "is_pr_environment" {
  description = "Whether this is a PR environment."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Labels to apply to all resources."
  type        = map(string)
  default     = {}
}
