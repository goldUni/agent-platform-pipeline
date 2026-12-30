.PHONY: help setup install sync lock validate validate-terraform validate-python validate-yaml

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

setup: ## Configure agent repo with your GitHub org (usage: make setup ORG=my-org)
ifndef ORG
	$(error ORG is required. Usage: make setup ORG=my-org)
endif
	@if [ ! -f .github/workflows/deploy.yml ]; then \
		echo "Error: .github/workflows/deploy.yml not found."; \
		echo "Run this from the root of your agent repo."; \
		exit 1; \
	fi
	@if grep -q '<org>' .github/workflows/deploy.yml; then \
		sed -i.bak 's|<org>|$(ORG)|g' .github/workflows/deploy.yml && \
		rm -f .github/workflows/deploy.yml.bak && \
		echo "Updated deploy.yml to use: $(ORG)/agent-platform-pipeline"; \
	else \
		echo "No <org> placeholder found — already configured."; \
	fi
	@echo ""
	@echo "Next steps:"
	@echo "  1. Add repo secret AWS_ROLE_ARN with your OIDC role ARN"
	@echo "  2. Update agent.yaml with your agent name and settings"
	@echo "  3. Push to main to deploy"

# ---------------------------------------------------------------------------
# Python / uv
# ---------------------------------------------------------------------------

install: ## Install dependencies into .venv using uv
	uv sync --all-extras

sync: ## Sync dependencies from lockfile
	uv sync

lock: ## Update uv.lock from pyproject.toml
	uv lock

# ---------------------------------------------------------------------------
# Validation
# ---------------------------------------------------------------------------

validate: validate-terraform validate-python validate-yaml ## Run all validations

validate-terraform: ## Validate Terraform formatting and config
	terraform fmt -check -recursive
	@cd terraform/modules/aws-agentcore && terraform init -backend=false -input=false > /dev/null 2>&1 && terraform validate
	@cd bootstrap/aws-platform-setup && terraform init -backend=false -input=false > /dev/null 2>&1 && terraform validate

validate-python: ## Compile-check all Python files
	@find . -name "*.py" -not -path "./.venv/*" -not -path "./.terraform/*" -not -path "*__pycache__*" | while read f; do \
		uv run python -m py_compile "$$f" && echo "  OK $$f"; \
	done

validate-yaml: ## Validate all agent.yaml files
	@find . -name "agent.yaml" -not -path "./.venv/*" | while read f; do \
		uv run python -c "import yaml; yaml.safe_load(open('$$f'))" && echo "  OK $$f"; \
	done
