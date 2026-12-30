# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2025-12-30

### Added
- Central reusable CI/CD pipeline (`standard-agent-deploy.yml`) with `workflow_call` support
- AWS Bedrock AgentCore Terraform module (ECR, IAM, Memory, Agent Runtime)
- GCP Vertex AI and Azure AI Terraform interface stubs for multi-cloud expansion
- Runtime templates: `Dockerfile.agent` and `entrypoint_wrapper.py` with OpenTelemetry tracing
- Bootstrap Terraform config for AWS account setup (S3 state, OIDC provider)
- Complete starter-app example with Strands multi-agent Graph orchestrator
- `/scaffold-agent` Claude Code skill for generating compliant agent repos
- CI workflow with Terraform, Python, YAML, and Dockerfile validation
- Release workflow with tag-based versioning and auto-generated release notes
- Makefile with setup, install, validate, and release targets
- uv integration for fast Python dependency management
