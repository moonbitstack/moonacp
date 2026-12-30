// Agent capabilities, implementation metadata, and authentication methods.

///|
/// Content kinds the agent accepts inside a prompt.
#derive(Eq)
pub(all) struct PromptCapabilities {
  image : Bool
  audio : Bool
  embedded_context : Bool
  meta : Json?
}

///|
pub extend PromptCapabilities with Eq::{equal, not_equal}

///|
/// Nothing supported: no images, no audio, no embedded context.
pub fn PromptCapabilities::none() -> PromptCapabilities {
  { image: false, audio: false, embedded_context: false, meta: None, }
}

///|
pub extend PromptCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for PromptCapabilities with fn to_json(self) {
  json_of([
    ("image", json_bool(true_or_none(self.image))),
    ("audio", json_bool(true_or_none(self.audio))),
    ("embeddedContext", json_bool(true_or_none(self.embedded_context))),
    ("_meta", self.meta),
  ])
}

///|
fn true_or_none(value : Bool) -> Bool? {
  if value {
    Some(true)
  } else {
    None
  }
}

///|
pub extend PromptCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PromptCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    image: bool_member(fields, "image", path).unwrap_or(false),
    audio: bool_member(fields, "audio", path).unwrap_or(false),
    embedded_context: bool_member(fields, "embeddedContext", path).unwrap_or(
      false,
    ),
    meta: meta_of(fields, path),
  }
}

///|
/// MCP transports the agent can connect to.
#derive(Eq)
pub(all) struct McpCapabilities {
  http : Bool
  sse : Bool
  meta : Json?
}

///|
pub extend McpCapabilities with Eq::{equal, not_equal}

///|
/// No MCP transport supported.
pub fn McpCapabilities::none() -> McpCapabilities {
  { http: false, sse: false, meta: None, }
}

///|
pub extend McpCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for McpCapabilities with fn to_json(self) {
  json_of([
    ("http", json_bool(true_or_none(self.http))),
    ("sse", json_bool(true_or_none(self.sse))),
    ("_meta", self.meta),
  ])
}

///|
pub extend McpCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for McpCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    http: bool_member(fields, "http", path).unwrap_or(false),
    sse: bool_member(fields, "sse", path).unwrap_or(false),
    meta: meta_of(fields, path),
  }
}

///|
/// Session methods beyond `session/new`. Each flag is a promise to answer that method.
#derive(Eq)
pub(all) struct SessionCapabilities {
  list : Bool
  delete : Bool
  additional_directories : Bool
  resume_session : Bool
  close : Bool
  meta : Json?
}

///|
pub extend SessionCapabilities with Eq::{equal, not_equal}

///|
/// No session method beyond `session/new`.
pub fn SessionCapabilities::none() -> SessionCapabilities {
  {
    list: false,
    delete: false,
    additional_directories: false,
    resume_session: false,
    close: false,
    meta: None,
  }
}

///|
pub extend SessionCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionCapabilities with fn to_json(self) {
  json_of([
    ("list", presence(self.list)),
    ("delete", presence(self.delete)),
    ("additionalDirectories", presence(self.additional_directories)),
    ("resume", presence(self.resume_session)),
    ("close", presence(self.close)),
    ("_meta", self.meta),
  ])
}

///|
/// The schema marks a supported feature with an empty object rather than `true`.
fn presence(value : Bool) -> Json? {
  if value {
    Some(Json::empty_object())
  } else {
    None
  }
}

///|
fn presence_of(fields : Map[String, Json], key : String) -> Bool {
  match fields.get(key) {
    Some(Object(_)) => true
    Some(True) => true
    _ => false
  }
}

///|
pub extend SessionCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    list: presence_of(fields, "list"),
    delete: presence_of(fields, "delete"),
    additional_directories: presence_of(fields, "additionalDirectories"),
    resume_session: presence_of(fields, "resume"),
    close: presence_of(fields, "close"),
    meta: meta_of(fields, path),
  }
}

///|
/// Authentication the agent offers.
#derive(Eq)
pub(all) struct AgentAuthCapabilities {
  logout : Bool
  meta : Json?
}

///|
pub extend AgentAuthCapabilities with Eq::{equal, not_equal}

///|
/// No authentication step offered.
pub fn AgentAuthCapabilities::none() -> AgentAuthCapabilities {
  { logout: false, meta: None, }
}

///|
pub extend AgentAuthCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for AgentAuthCapabilities with fn to_json(self) {
  json_of([
    ("logout", if self.logout { Some(Json::empty_object()) } else { None }),
    ("_meta", self.meta),
  ])
}

///|
pub extend AgentAuthCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AgentAuthCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  { logout: presence_of(fields, "logout"), meta: meta_of(fields, path), }
}

///|
/// Everything the agent says it can do, sent back from `initialize`.
#derive(Eq)
pub(all) struct AgentCapabilities {
  load_session : Bool
  prompt : PromptCapabilities
  mcp : McpCapabilities
  session : SessionCapabilities
  auth : AgentAuthCapabilities?
  meta : Json?
}

///|
pub extend AgentCapabilities with Eq::{equal, not_equal}

///|
/// An agent that supports only `session/new` and `session/prompt`.
pub fn AgentCapabilities::none() -> AgentCapabilities {
  {
    load_session: false,
    prompt: PromptCapabilities::none(),
    mcp: McpCapabilities::none(),
    session: SessionCapabilities::none(),
    auth: None,
    meta: None,
  }
}

///|
pub extend AgentCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for AgentCapabilities with fn to_json(self) {
  json_of([
    ("loadSession", json_bool(true_or_none(self.load_session))),
    ("promptCapabilities", Some(write(self.prompt))),
    ("mcpCapabilities", Some(write(self.mcp))),
    ("sessionCapabilities", Some(write(self.session))),
    ("auth", self.auth.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend AgentCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AgentCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    load_session: bool_member(fields, "loadSession", path).unwrap_or(false),
    prompt: object_member(fields, "promptCapabilities", path).unwrap_or(
      PromptCapabilities::none(),
    ),
    mcp: object_member(fields, "mcpCapabilities", path).unwrap_or(
      McpCapabilities::none(),
    ),
    session: object_member(fields, "sessionCapabilities", path).unwrap_or(
      SessionCapabilities::none(),
    ),
    auth: object_member(fields, "auth", path),
    meta: meta_of(fields, path),
  }
}

///|
/// A name and version, for the log and the about box.
#derive(Eq)
pub(all) struct Implementation {
  name : String
  version : String
  title : String?
  meta : Json?
}

///|
pub extend Implementation with Eq::{equal, not_equal}

///|
/// A name and a version, which is all the protocol asks for.
pub fn Implementation::new(name : String, version : String) -> Implementation {
  { name, version, title: None, meta: None, }
}

///|
pub extend Implementation with @json.ToJson::{to_json}

///|
pub impl ToJson for Implementation with fn to_json(self) {
  json_of([
    ("name", Some(Json::string(self.name))),
    ("version", Some(Json::string(self.version))),
    ("title", json_string(self.title)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Implementation with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Implementation with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    name: required_string(fields, "name", path),
    version: required_string(fields, "version", path),
    title: string_member(fields, "title", path),
    meta: meta_of(fields, path),
  }
}
