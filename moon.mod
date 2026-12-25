name = "moonbitstack/moonacp"

version = "0.3.1"

readme = "README.md"

repository = "https://github.com/moonbitstack/moonacp"

license = "Apache-2.0"

keywords = [
  "acp",
  "agent-client-protocol",
  "agent",
  "client",
  "editor",
  "coding-agent",
  "zed",
  "json-rpc",
  "jsonrpc",
  "rpc",
  "asgi",
  "stdio",
  "stdin",
  "websocket",
  "ws",
  "sse",
  "http",
  "streamable-http",
  "http-client",
  "remote",
  "session",
  "prompt",
  "streaming",
  "tool-call",
  "permission",
  "terminal",
  "elicitation",
  "protocol",
  "async",
  "server",
  "opentelemetry",
  "otel",
  "tracing",
  "telemetry",
  "gen-ai",
  "semantic-conventions",
]

description = "The Agent Client Protocol for MoonBit: editors talking to agents, over ASGI or stdio."

source = "src"

import {
  "moonbitlang/async@0.22.11",
  "moonbitstack/moonjrpc@0.3.1",
  "moonbitstack/moonasgi@0.15.2",
  "moonbitstack/moonfetch@0.4.1",
  "moonbitstack/moonjson@0.6.1",
  "moonbitstack/moonhttp@0.18.1",
  "moonbitstack/moonnet@0.5.1",
  "moonbitstack/moonseed@0.3.0",
  "moonbitstack/moontel@0.4.2",
  "moonbitstack/mooncrdt@0.2.2",
}
