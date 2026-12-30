locals {
  runtime_name = "${var.agent_name}_${var.environment}"
  common_tags = merge(var.tags, {
    Agent       = var.agent_name
    Environment = var.environment
    ManagedBy   = "agent-platform-pipeline"
  })
}

# ---------------------------------------------------------------------------
# ECR Repository
# ---------------------------------------------------------------------------
resource "aws_ecr_repository" "agent" {
  name                 = "${var.agent_name}/${var.environment}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = var.is_pr_environment

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = local.common_tags
}

resource "aws_ecr_lifecycle_policy" "agent" {
  repository = aws_ecr_repository.agent.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 10
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Bedrock AgentCore Memory
# ---------------------------------------------------------------------------
resource "aws_bedrockagentcore_memory" "agent" {
  name = local.runtime_name

  event_expiry_duration = var.memory_ttl_days * 86400 # Convert days to seconds

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# IAM Role - Least Privilege
# ---------------------------------------------------------------------------
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

resource "aws_iam_role" "agent_runtime" {
  name = "${local.runtime_name}_runtime"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "agent_runtime" {
  name = "${local.runtime_name}_policy"
  role = aws_iam_role.agent_runtime.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "BedrockInvoke"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ]
        Resource = "arn:aws:bedrock:${data.aws_region.current.region}::foundation-model/*"
      },
      {
        Sid    = "ECRPull"
        Effect = "Allow"
        Action = [
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:GetAuthorizationToken"
        ]
        Resource = [
          aws_ecr_repository.agent.arn,
          "arn:aws:ecr:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:repository/*"
        ]
      },
      {
        Sid    = "CloudWatchLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/agentcore/${local.runtime_name}:*"
      },
      {
        Sid    = "AgentCoreMemory"
        Effect = "Allow"
        Action = [
          "bedrock:GetMemory",
          "bedrock:PutMemory",
          "bedrock:DeleteMemory"
        ]
        Resource = aws_bedrockagentcore_memory.agent.arn
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Bedrock AgentCore Agent Runtime
# ---------------------------------------------------------------------------
resource "aws_bedrockagentcore_agent_runtime" "agent" {
  agent_runtime_name = local.runtime_name

  network_configuration {
    network_mode = "PUBLIC"
  }

  agent_runtime_artifact {
    container_configuration {
      container_uri = var.image_uri
    }
  }

  role_arn = aws_iam_role.agent_runtime.arn

  environment_variables = {
    AGENTCORE_MEMORY_ID = aws_bedrockagentcore_memory.agent.id
    PORT                = "8080"
  }

  tags = local.common_tags
}
