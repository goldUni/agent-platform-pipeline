"""Cloud-agnostic Strands multi-agent orchestrator using Graph.

This is the starter-app reference implementation demonstrating a multi-agent
setup with a coordinator, researcher, and writer working in a graph topology.
"""
from pathlib import Path

from strands import Agent
from strands.models.bedrock import BedrockModel
from strands.multiagent.graph import Graph, GraphNode

_PROMPTS_DIR = Path(__file__).resolve().parent.parent / "prompts"


def _load_prompt(filename: str) -> str:
    return (_PROMPTS_DIR / filename).read_text()


def create_coordinator() -> Agent:
    model = BedrockModel(model_id="us.anthropic.claude-sonnet-4-20250514")
    return Agent(
        model=model,
        system_prompt=_load_prompt("system.md"),
    )


def create_specialist(role: str, instructions: str) -> Agent:
    model = BedrockModel(model_id="us.anthropic.claude-sonnet-4-20250514")
    return Agent(
        model=model,
        system_prompt=f"You are a {role}. {instructions}",
    )


def handler(prompt: str, session_id: str | None = None, **kwargs) -> str:
    """Entrypoint invoked by the platform wrapper."""
    coordinator = create_coordinator()
    researcher = create_specialist("researcher", "Find and summarize information accurately.")
    writer = create_specialist("writer", "Draft clear, well-structured, concise responses.")

    graph = Graph(name="starter_agent_graph")
    coordinator_node = GraphNode(name="coordinator", agent=coordinator)
    researcher_node = GraphNode(name="researcher", agent=researcher)
    writer_node = GraphNode(name="writer", agent=writer)

    coordinator_node >> researcher_node >> writer_node
    graph.add_nodes(coordinator_node, researcher_node, writer_node)

    result = graph.run(prompt)
    return str(result)
