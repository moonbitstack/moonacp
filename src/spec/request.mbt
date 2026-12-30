// Session lifecycle requests: new, load, resume, and configuration option setter.

///|
/// Starts a conversation. The working directory is where the agent reads and writes.
#derive(Eq)
pub(all) struct NewSession {
  cwd : String
  additional_directories : Array[String]?
  mcp_servers : Array[McpServer]
  meta : Json?
}

///|
pub extend NewSession with Eq::{equal, not_equal}

///|
pub extend NewSession with @json.ToJson::{to_json}

///|
pub impl ToJson for NewSession with fn to_json(self) {
  json_of([
    ("cwd", Some(Json::string(self.cwd))),
    (
      "additionalDirectories",
      json_list(self.additional_directories, Json::string),
    ),
    ("mcpServers", Some(Json::array(self.mcp_servers.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend NewSession with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for NewSession with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    cwd: required_string(fields, "cwd", path),
    additional_directories: list_member(fields, "additionalDirectories", path, (
      value,
      at,
    ) => text_of(value, at)),
    mcp_servers: required_list(fields, "mcpServers", path, (value, at) => {
      read(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// Reopens a session and replays its history as updates.
#derive(Eq)
pub(all) struct LoadSession {
  session_id : String
  cwd : String
  additional_directories : Array[String]?
  mcp_servers : Array[McpServer]
  meta : Json?
}

///|
pub extend LoadSession with Eq::{equal, not_equal}

///|
pub extend LoadSession with @json.ToJson::{to_json}

///|
pub impl ToJson for LoadSession with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("cwd", Some(Json::string(self.cwd))),
    (
      "additionalDirectories",
      json_list(self.additional_directories, Json::string),
    ),
    ("mcpServers", Some(Json::array(self.mcp_servers.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend LoadSession with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for LoadSession with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    cwd: required_string(fields, "cwd", path),
    additional_directories: list_member(fields, "additionalDirectories", path, (
      value,
      at,
    ) => text_of(value, at)),
    mcp_servers: required_list(fields, "mcpServers", path, (value, at) => {
      read(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// Reattaches to a session without replaying its history.
#derive(Eq)
pub(all) struct ResumeSession {
  session_id : String
  cwd : String
  additional_directories : Array[String]?
  mcp_servers : Array[McpServer]?
  meta : Json?
}

///|
pub extend ResumeSession with Eq::{equal, not_equal}

///|
pub extend ResumeSession with @json.ToJson::{to_json}

///|
pub impl ToJson for ResumeSession with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("cwd", Some(Json::string(self.cwd))),
    (
      "additionalDirectories",
      json_list(self.additional_directories, Json::string),
    ),
    ("mcpServers", json_list_of(self.mcp_servers)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ResumeSession with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ResumeSession with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    cwd: required_string(fields, "cwd", path),
    additional_directories: list_member(fields, "additionalDirectories", path, (
      value,
      at,
    ) => text_of(value, at)),
    mcp_servers: list_member(fields, "mcpServers", path, (value, at) => {
      read(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// Sets a configuration option.
#derive(Eq)
pub(all) enum ConfigValueId {
  Value(String)
  Boolean(Bool)
}

///|
pub extend ConfigValueId with Eq::{equal, not_equal}

///|
/// Sets one configuration option.
#derive(Eq)
pub(all) struct SetConfigOption {
  session_id : String
  config_id : String
  value : ConfigValueId
  meta : Json?
}

///|
pub extend SetConfigOption with Eq::{equal, not_equal}

///|
pub extend SetConfigOption with @json.ToJson::{to_json}

///|
pub impl ToJson for SetConfigOption with fn to_json(self) {
  let base = json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("configId", Some(Json::string(self.config_id))),
    ("_meta", self.meta),
  ])
  match self.value {
    Value(value) =>
      merge_json(base, json_of([("value", Some(Json::string(value)))]))
    Boolean(value) =>
      json_tagged(
        merge_json(base, json_of([("value", Some(Json::boolean(value)))])),
        "type",
        "boolean",
      )
  }
}

///|
pub extend SetConfigOption with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SetConfigOption with fn from_json(json, path) {
  let fields = expect_object(json, path)
  let value = match string_member(fields, "type", path) {
    Some("boolean") =>
      ConfigValueId::Boolean(
        bool_of(required(fields, "value", path), path.add_key("value")),
      )
    _ => ConfigValueId::Value(required_string(fields, "value", path))
  }
  {
    session_id: required_string(fields, "sessionId", path),
    config_id: required_string(fields, "configId", path),
    value,
    meta: meta_of(fields, path),
  }
}
