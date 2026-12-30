# Agent Platform Pipeline

A centralized, multi-cloud-ready CI/CD platform library for deploying single-agent and multi-agent AI applications. Works like a Jenkins Shared Library — teams call one reusable workflow from their repos with a 10-line config and ship to production.

Built for solo engineers, startups, and teams of 20+ using [Strands Agents SDK](https://github.com/strands-agents/sdk-python) on AWS Bedrock AgentCore, with expansion paths to GCP Vertex AI and Azure AI.

## Architecture

```
agent-platform-pipeline/
  .github/workflows/
    standard-agent-deploy.yml        # Central reusable CI/CD pipeline (workflow_call)
  templates/
    Dockerfile.agent                 # linux/arm64 Python 3.12 container template
    entrypoint_wrapper.py            # Thin BedrockAgentCoreApp runtime adapter + OTel
  terraform/modules/
    aws-agentcore/                   # Full AWS implementation (ECR, IAM, Memory, Runtime)
    gcp-vertex/                      # GCP stub (same Terraform contract)
    azure-ai/                        # Azure stub (same Terraform contract)
  bootstrap/aws-platform-setup/      # One-time AWS account bootstrap (S3 state, OIDC)
  examples/starter-app/              # Complete working reference application
  src/                               # Shared Python utilities
```

### How It Works

```
Your Agent Repo                          This Platform Library
┌─────────────────────┐                  ┌──────────────────────────────┐
│ agent.yaml          │  workflow_call   │ standard-agent-deploy.yml    │
│ agent/src/          │ ───────────────> │   1. Parse agent.yaml        │
│ agent/evals/        │  secrets:inherit │   2. Run quality gate        │
│ .github/workflows/  │                  │   3. Build & push ARM64 image│
│   deploy.yml (10L)  │                  │   4. Terraform apply/destroy │
└─────────────────────┘                  └──────────────────────────────┘
```

## Quick Start

### Prerequisites

- AWS account with admin access (for one-time bootstrap)
- GitHub organization (for OIDC trust)
- Terraform >= 1.5.0
- Python >= 3.12
- [uv](https://docs.astral.sh/uv/) (install: `curl -LsSf https://astral.sh/uv/install.sh | sh`)

### 1. Bootstrap AWS (once per account)

```bash
cd bootstrap/aws-platform-setup

# Set your GitHub org
terraform init
terraform apply -var="github_org=your-org-name"
```

Save the output `github_actions_role_arn` — you'll need it as a repo secret.

### 2. Create Your Agent Repo

Copy the starter app or use the `/scaffold-agent` command in Claude Code:

```bash
cp -r examples/starter-app/ ../my-agent
cd ../my-agent
git init
uv sync --all-extras   # Creates .venv and installs all dependencies
```

Your repo will contain:

| File | Purpose |
|------|---------|
| `agent.yaml` | Agent manifest (name, cloud, thresholds) |
| `agent/src/orchestrator.py` | Cloud-agnostic Strands agent logic |
| `agent/prompts/system.md` | System prompt |
| `agent/evals/test_evals.py` | Quality gate tests |
| `agent/pyproject.toml` | Python dependencies |
| `.github/workflows/deploy.yml` | 10-line workflow calling this platform |

### 3. Configure

Add the repo secret `AWS_ROLE_ARN` with the OIDC role ARN from the bootstrap step.

Then run the setup command to wire your GitHub org into the deploy workflow:

```bash
make setup ORG=your-org
```

This replaces the `<org>` placeholder in `.github/workflows/deploy.yml` so it points to your copy of agent-platform-pipeline.

### 4. Deploy

| Trigger | Environment | Behavior |
|---------|-------------|----------|
| Push to `main` | `prod` | Full deploy to production |
| Open a PR | `pr` | Isolated PR environment |
| Close/merge PR | `pr-close` | Auto-destroy PR environment |

## agent.yaml Reference

Every agent repo must include an `agent.yaml` in its root:

```yaml
name: my_agent              # Underscore-safe name (required)
cloud: aws                  # Target cloud: aws | gcp | azure (required)
framework: strands           # Agent framework (required)
entrypoint: agent.src.orchestrator:handler  # Python import path (required)
memory_ttl_days: 30          # Memory retention in days (required)
eval_threshold: 0.8          # Minimum eval score 0.0-1.0 (required)
mode: single                 # single | multi (optional, default: single)
```

### Single vs Multi Agent Mode

**Single mode** — one Strands `Agent` handles all requests:

```python
from strands import Agent
from strands.models.bedrock import BedrockModel

def handler(prompt, session_id=None, **kwargs):
    agent = Agent(model=BedrockModel(model_id="us.anthropic.claude-sonnet-4-20250514"))
    return str(agent(prompt))
```

**Multi mode** — Strands `Graph` orchestrates specialist agents:

```python
from strands.multiagent.graph import Graph, GraphNode

coordinator_node >> researcher_node >> writer_node
graph.add_nodes(coordinator_node, researcher_node, writer_node)
result = graph.run(prompt)
```

See `examples/starter-app/` for a complete multi-agent implementation.

## Pipeline Details

### Quality Gate

The pipeline runs `pytest agent/evals/` before every deploy. If the eval score falls below `eval_threshold`, the deploy is blocked. Write your evals in `agent/evals/test_evals.py`:

```python
def test_basic_response():
    from agent.src.orchestrator import handler
    result = handler("Hello, what can you help me with?")
    assert result is not None
    assert len(result) > 0
```

### AWS AgentCore Constraints

- Docker images are built for `linux/arm64`
- HTTP server listens on port `8080`
- Runtime names use underscores only (no hyphens)
- `AGENTCORE_MEMORY_ID` environment variable is injected automatically
- OpenTelemetry tracing is enabled via the entrypoint wrapper

### Infrastructure Provisioned (per agent)

| Resource | Purpose |
|----------|---------|
| `aws_ecr_repository` | Container registry (immutable tags, force-delete for PR envs) |
| `aws_bedrockagentcore_memory` | Session memory with configurable TTL |
| `aws_iam_role` | Least-privilege role (Bedrock invoke, ECR pull, CloudWatch, Memory) |
| `aws_bedrockagentcore_agent_runtime` | AgentCore runtime referencing ECR image |

### Terraform State

State is stored in S3 with DynamoDB locking, keyed per agent and environment:

```
s3://agent-platform-tfstate/<agent-name>/<environment>.tfstate
```

## Multi-Cloud Expansion

The Terraform modules for GCP Vertex AI (`terraform/modules/gcp-vertex/`) and Azure AI (`terraform/modules/azure-ai/`) expose the same variable and output contract as the AWS module. To add a new cloud:

1. Implement the resources in the stub module
2. Add a cloud-specific job in `standard-agent-deploy.yml`
3. Teams switch by changing `cloud: gcp` in their `agent.yaml` — zero changes to agent logic

## Development

### Validation

```bash
make install               # Create .venv and install all deps via uv
make validate              # Run all checks (Terraform + Python + YAML)
make validate-terraform    # Terraform fmt and validate only
make validate-python       # Python compile-check only
make validate-yaml         # agent.yaml validation only
make lock                  # Update uv.lock from pyproject.toml
make sync                  # Sync deps from lockfile

# Evals (from an agent repo)
uv run pytest agent/evals/ -v
```

### Releases

This project uses [Semantic Versioning](https://semver.org/) with tag-based releases via GitHub Actions.

Pushing a `v*` tag triggers the release workflow which validates the project, verifies the tag matches `pyproject.toml`, auto-generates release notes from commits, and creates a GitHub Release. Tags containing `-rc`, `-beta`, or `-alpha` are marked as pre-releases.

```bash
make version              # Show current version
make release-patch        # Bump patch (0.1.0 -> 0.1.1)
make release-minor        # Bump minor (0.1.0 -> 0.2.0)
make release-major        # Bump major (0.1.0 -> 1.0.0)
make release V=2.0.0      # Set exact version
git push origin main --tags  # Push to trigger the release workflow
```

All changes are tracked in [CHANGELOG.md](CHANGELOG.md).

### Project Structure Conventions

- **Agent logic** goes in `orchestrator.py` — must be cloud-agnostic (no AWS/GCP/Azure imports)
- **Runtime adapters** (`entrypoint_wrapper.py`) handle platform-specific concerns — provided by this library, not by application repos
- **Terraform modules** share identical `variables.tf` / `outputs.tf` contracts across clouds
- **PR environments** are fully isolated and auto-destroyed on merge/close

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on submitting issues, feature requests, and pull requests.

## License

This project is licensed under the [Apache License 2.0](LICENSE).
