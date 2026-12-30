.PHONY: help setup install sync lock validate validate-terraform validate-python validate-yaml release release-patch release-minor release-major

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

# ---------------------------------------------------------------------------
# Release
# ---------------------------------------------------------------------------

CURRENT_VERSION := $(shell uv run python -c "import re; print(re.search(r'version\s*=\s*\"(.+?)\"', open('pyproject.toml').read()).group(1))")

version: ## Show current version
	@echo "$(CURRENT_VERSION)"

release: ## Create a release tag and push (usage: make release V=x.y.z)
	@if [ -z "$(V)" ]; then echo "Error: V is required. Usage: make release V=1.0.0"; exit 1; fi
	@echo "Creating release v$(V)..."
	@sed -i.bak 's/^version = ".*"/version = "$(V)"/' pyproject.toml && rm -f pyproject.toml.bak
	@git add pyproject.toml uv.lock 2>/dev/null || true
	@git diff --cached --quiet && echo "Version already at $(V), skipping commit." || git commit -m "chore: bump version to $(V)"
	@git tag -a "v$(V)" -m "Release v$(V)" 2>/dev/null || (echo "Tag v$(V) already exists. Delete it first with: git tag -d v$(V)" && exit 1)
	@echo ""
	@echo "Release v$(V) tagged. Push with:"
	@echo "  git push origin main --tags"

release-patch: ## Bump patch version and tag (0.1.0 -> 0.1.1)
	@NEW=$$(uv run python -c "v='$(CURRENT_VERSION)'.split('.');v[2]=str(int(v[2])+1);print('.'.join(v))") && \
	$(MAKE) release V=$$NEW

release-minor: ## Bump minor version and tag (0.1.0 -> 0.2.0)
	@NEW=$$(uv run python -c "v='$(CURRENT_VERSION)'.split('.');v[1]=str(int(v[1])+1);v[2]='0';print('.'.join(v))") && \
	$(MAKE) release V=$$NEW

release-major: ## Bump major version and tag (0.1.0 -> 1.0.0)
	@NEW=$$(uv run python -c "v='$(CURRENT_VERSION)'.split('.');v[0]=str(int(v[0])+1);v[1]='0';v[2]='0';print('.'.join(v))") && \
	$(MAKE) release V=$$NEW
