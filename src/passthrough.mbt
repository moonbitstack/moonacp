// Zero-dependency MCP descriptor passthrough bridge between ACP and MCP JSON shapes.

///|
/// Pure descriptor annotations compatible with MCP `ToolAnnotations`.
#derive(Eq)
pub(all) struct McpAnnotations {
  title : String?
  read_only_hint : Bool?
  destructive_hint : Bool?
  idempotent_hint : Bool?
  open_world_hint : Bool?
}

///|
pub extend McpAnnotations with Eq::{equal, not_equal}

///|
pub impl ToJson for McpAnnotations with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("readOnlyHint", json_bool(self.read_only_hint)),
    ("destructiveHint", json_bool(self.destructive_hint)),
    ("idempotentHint", json_bool(self.idempotent_hint)),
    ("openWorldHint", json_bool(self.open_world_hint)),
  ])
}

///|
pub impl @json.FromJson for McpAnnotations with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    read_only_hint: bool_member(fields, "readOnlyHint", path),
    destructive_hint: bool_member(fields, "destructiveHint", path),
    idempotent_hint: bool_member(fields, "idempotentHint", path),
    open_world_hint: bool_member(fields, "openWorldHint", path),
  }
}

///|
/// Pure descriptor for an MCP tool without importing any MCP runtime package.
#derive(Eq)
pub(all) struct McpToolDesc {
  name : String
  description : String?
  input_schema : Json
  annotations : McpAnnotations?
}

///|
pub extend McpToolDesc with Eq::{equal, not_equal}

///|
pub impl ToJson for McpToolDesc with fn to_json(self) {
  json_of([
    ("name", Some(Json::string(self.name))),
    ("description", json_string(self.description)),
    ("inputSchema", Some(self.input_schema)),
    ("annotations", self.annotations.map(write)),
  ])
}

///|
pub impl @json.FromJson for McpToolDesc with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    name: required_string(fields, "name", path),
    description: string_member(fields, "description", path),
    input_schema: required(fields, "inputSchema", path),
    annotations: object_member(fields, "annotations", path),
  }
}

///|
/// Pure descriptor for an MCP resource convertible to/from ACP `ResourceLink`.
#derive(Eq)
pub(all) struct McpResourceDesc {
  uri : String
  name : String
  title : String?
  description : String?
  mime_type : String?
  size : Int64?
}

///|
pub extend McpResourceDesc with Eq::{equal, not_equal}

///|
pub fn McpResourceDesc::to_link(self : McpResourceDesc) -> ResourceLink {
  {
    uri: self.uri,
    name: self.name,
    title: self.title,
    description: self.description,
    mime_type: self.mime_type,
    size: self.size,
    annotations: None,
    meta: None,
  }
}

///|
pub fn McpResourceDesc::of_link(link : ResourceLink) -> McpResourceDesc {
  {
    uri: link.uri,
    name: link.name,
    title: link.title,
    description: link.description,
    mime_type: link.mime_type,
    size: link.size,
  }
}

///|
/// Checks that a URI uses an allowed non-executable scheme.
pub fn is_safe_mcp_uri(uri : String) -> Bool {
  let lower = uri.to_lower()
  if lower.has_prefix("javascript:") ||
    lower.has_prefix("vbscript:") ||
    lower.has_prefix("data:") {
    return false
  }
  lower.has_prefix("https://") ||
  lower.has_prefix("http://") ||
  lower.has_prefix("file://") ||
  lower.has_prefix("mcp://") ||
  lower.has_prefix("resource://") ||
  !lower.contains(":")
}

///|
/// Returns the server's endpoint string (`url` for HTTP/SSE, `command` for stdio).
pub fn McpServer::endpoint(self : McpServer) -> String {
  match self {
    Http(server) => server.url
    Sse(server) => server.url
    Stdio(server) => server.command
  }
}

///|
/// Checks whether an `McpServer` descriptor has a safe endpoint URI/command.
pub fn McpServer::is_safe(self : McpServer) -> Bool {
  match self {
    Http(server) => is_safe_mcp_uri(server.url) && server.url != ""
    Sse(server) => is_safe_mcp_uri(server.url) && server.url != ""
    Stdio(server) => server.command != "" && !server.command.contains("\u0000")
  }
}
