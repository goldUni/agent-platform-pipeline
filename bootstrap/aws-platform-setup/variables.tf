variable "state_bucket_name" {
  description = "Name of the S3 bucket for Terraform state."
  type        = string
  default     = "agent-platform-tfstate"
}

variable "github_org" {
  description = "GitHub organization name for OIDC trust."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name for OIDC trust (e.g. 'agent-platform-pipeline')."
  type        = string
  default     = "agent-platform-pipeline"
}

variable "aws_region" {
  description = "AWS region to create resources in."
  type        = string
  default     = "us-east-1"
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default = {
    ManagedBy = "agent-platform-bootstrap"
  }
}
