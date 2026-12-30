"""Strands Evals quality gate tests for starter_agent."""
import pytest


def test_basic_response():
    """Verify the agent returns a non-empty response."""
    from agent.src.orchestrator import handler

    result = handler("Hello, what can you help me with?")
    assert result is not None
    assert len(result) > 0


def test_relevance():
    """Verify the agent response is relevant to the prompt."""
    from agent.src.orchestrator import handler

    result = handler("What is 2 + 2?")
    assert "4" in result


def test_handler_accepts_kwargs():
    """Verify the handler accepts session_id and extra kwargs."""
    from agent.src.orchestrator import handler

    result = handler(
        prompt="Say hello.",
        session_id="test-session-001",
        AGENTCORE_MEMORY_ID="test-memory-id",
    )
    assert result is not None
