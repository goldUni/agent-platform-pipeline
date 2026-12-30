"""Shared orchestrator utilities for the agent platform.

This module provides cloud-agnostic helpers that application-level
orchestrators can import. All Strands SDK interactions belong here;
cloud-specific runtime concerns belong in entrypoint_wrapper.py.
"""
from typing import Any

from strands import Agent
from strands.models.bedrock import BedrockModel


def create_base_agent(
    system_prompt: str,
    model_id: str = "us.anthropic.claude-sonnet-4-20250514",
    tools: list[Any] | None = None,
) -> Agent:
    """Create a Strands Agent with standard defaults."""
    model = BedrockModel(model_id=model_id)
    kwargs: dict[str, Any] = {
        "model": model,
        "system_prompt": system_prompt,
    }
    if tools:
        kwargs["tools"] = tools
    return Agent(**kwargs)
