"""Thin runtime adapter for AWS Bedrock AgentCore.

Dynamically imports the agent entrypoint specified in agent.yaml,
wraps it in a BedrockAgentCoreApp HTTP server on port 8080,
and enables OpenTelemetry tracing.
"""
import importlib
import os

import yaml
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

# ---------------------------------------------------------------------------
# OpenTelemetry bootstrap
# ---------------------------------------------------------------------------
_otlp_endpoint = os.environ.get("OTEL_EXPORTER_OTLP_ENDPOINT")
if _otlp_endpoint:
    provider = TracerProvider()
    provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter(endpoint=_otlp_endpoint)))
    trace.set_tracer_provider(provider)

tracer = trace.get_tracer(__name__)

# ---------------------------------------------------------------------------
# Load agent.yaml and resolve entrypoint
# ---------------------------------------------------------------------------
_AGENT_YAML_PATH = os.environ.get("AGENT_YAML_PATH", "agent.yaml")

with open(_AGENT_YAML_PATH, "r") as f:
    _config = yaml.safe_load(f)

_entrypoint = _config["entrypoint"]  # e.g. "agent.src.orchestrator:handler"
_module_path, _callable_name = _entrypoint.rsplit(":", 1)
_module = importlib.import_module(_module_path)
_handler = getattr(_module, _callable_name)

# ---------------------------------------------------------------------------
# Bedrock AgentCore HTTP wrapper
# ---------------------------------------------------------------------------
AGENTCORE_MEMORY_ID = os.environ.get("AGENTCORE_MEMORY_ID", "")


def _invoke(prompt: str, session_id: str | None = None) -> str:
    """Invoke the agent handler with tracing."""
    with tracer.start_as_current_span("agent_invoke") as span:
        span.set_attribute("agent.name", _config.get("name", "unknown"))
        span.set_attribute("agent.session_id", session_id or "")
        return _handler(
            prompt=prompt,
            session_id=session_id,
            AGENTCORE_MEMORY_ID=AGENTCORE_MEMORY_ID,
        )


if __name__ == "__main__":
    from http.server import HTTPServer, BaseHTTPRequestHandler
    import json

    class AgentHandler(BaseHTTPRequestHandler):
        def do_POST(self):
            length = int(self.headers.get("Content-Length", 0))
            body = json.loads(self.rfile.read(length)) if length else {}
            prompt = body.get("prompt", "")
            session_id = body.get("session_id")
            try:
                result = _invoke(prompt, session_id)
                self._respond(200, {"response": result})
            except Exception as e:
                self._respond(500, {"error": str(e)})

        def do_GET(self):
            self._respond(200, {"status": "healthy"})

        def _respond(self, code: int, payload: dict):
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps(payload).encode())

    port = int(os.environ.get("PORT", "8080"))
    server = HTTPServer(("0.0.0.0", port), AgentHandler)
    print(f"Agent server listening on port {port}")
    server.serve_forever()
