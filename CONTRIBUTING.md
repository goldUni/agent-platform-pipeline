# Contributing to Agent Platform Pipeline

Thank you for your interest in contributing! This guide will help you get started.

## Ways to Contribute

- **Report bugs** by opening a [GitHub Issue](../../issues)
- **Suggest features** via [GitHub Discussions](../../discussions) or Issues
- **Add a cloud module** (GCP Vertex AI, Azure AI) by implementing a Terraform module stub
- **Improve templates** (Dockerfile, entrypoint wrapper, eval patterns)
- **Fix bugs** or improve documentation via Pull Requests

## Development Setup

### Prerequisites

- Python >= 3.12
- [uv](https://docs.astral.sh/uv/) (`curl -LsSf https://astral.sh/uv/install.sh | sh`)
- Terraform >= 1.5.0
- Git

### Clone and Validate

```bash
git clone https://github.com/Innovation-Labs/agent-platform-pipeline.git
cd agent-platform-pipeline
make validate
```

## Pull Request Process

1. **Fork** the repository and create a feature branch from `main`
2. **Make your changes** following the conventions below
3. **Validate** all files before committing:
   ```bash
   terraform fmt -recursive
   make validate
   ```
4. **Open a PR** against `main` with a clear description of what and why
5. The CI pipeline will automatically validate your changes

## Conventions

### Python
- Python 3.12+ only
- Agent logic must be cloud-agnostic — no direct AWS/GCP/Azure SDK imports in `orchestrator.py`
- Runtime-specific code belongs in `templates/entrypoint_wrapper.py` or cloud-specific adapters
- Use type hints for function signatures

### Terraform
- Every module must expose `variables.tf` and `outputs.tf` with the same contract as `aws-agentcore`
- Run `terraform fmt` before committing
- Use `validation` blocks on input variables where appropriate
- Tag all resources with `Agent`, `Environment`, and `ManagedBy`

### GitHub Actions
- Workflows must use `workflow_call` for reusability
- Use keyless OIDC authentication (no long-lived credentials)
- Pin action versions to full SHAs or major versions (`@v4`, not `@main`)

### Naming
- Agent names: lowercase, underscores only (`my_agent`, not `my-agent`)
- Terraform resources: descriptive, underscore-separated
- Python: standard PEP 8

## Adding a New Cloud Module

To implement GCP Vertex AI or Azure AI support:

1. Start from the existing stub in `terraform/modules/gcp-vertex/` or `terraform/modules/azure-ai/`
2. The `variables.tf` already matches the `aws-agentcore` contract — do not change variable names
3. Implement resources in `main.tf` that provision equivalent infrastructure:
   - Container registry
   - Agent memory / session store
   - Least-privilege IAM / service account
   - Agent runtime
4. Populate `outputs.tf` with real values (matching the output names)
5. Add a cloud-specific job in `.github/workflows/standard-agent-deploy.yml`
6. Add an example in `examples/` demonstrating the new cloud

## Code of Conduct

Be respectful, constructive, and inclusive. We're building tools to help teams ship AI agents — let's make it welcoming for everyone.

## License

By contributing, you agree that your contributions will be licensed under the [Apache License 2.0](LICENSE).
