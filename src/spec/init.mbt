// Connection initialization and authentication request/response types.

///|
/// The protocol version this library speaks. It only changes when the protocol breaks.
pub let protocol_version : Int32 = 1

///|
/// Opens the conversation: versions and capabilities, once per connection.
#derive(Eq)
pub(all) struct Initialize {
  protocol_version : Int32
  client_capabilities : ClientCapabilities
  client_info : Implementation?
  meta : Json?
}

///|
pub extend Initialize with Eq::{equal, not_equal}

///|
pub extend Initialize with @json.ToJson::{to_json}

///|
pub impl ToJson for Initialize with fn to_json(self) {
  json_of([
    ("protocolVersion", json_int(Some(self.protocol_version.to_int64()))),
    ("clientCapabilities", Some(write(self.client_capabilities))),
    ("clientInfo", self.client_info.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Initialize with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Initialize with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    protocol_version: int_of(
      required(fields, "protocolVersion", path),
      path.add_key("protocolVersion"),
    ).to_int(),
    client_capabilities: object_member(fields, "clientCapabilities", path).unwrap_or(
      ClientCapabilities::none(),
    ),
    client_info: object_member(fields, "clientInfo", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The answer to `initialize`.
#derive(Eq)
pub(all) struct Initialized {
  protocol_version : Int32
  capabilities : AgentCapabilities
  auth_methods : Array[AuthMethod]
  agent_info : Implementation?
  meta : Json?
}

///|
pub extend Initialized with Eq::{equal, not_equal}

///|
/// A first answer for an agent that supports nothing beyond `session/new`: the version, no
/// capabilities, no authentication.
pub fn Initialized::new() -> Initialized {
  {
    protocol_version,
    capabilities: AgentCapabilities::none(),
    auth_methods: [],
    agent_info: None,
    meta: None,
  }
}

///|
pub extend Initialized with @json.ToJson::{to_json}

///|
pub impl ToJson for Initialized with fn to_json(self) {
  json_of([
    ("protocolVersion", json_int(Some(self.protocol_version.to_int64()))),
    ("agentCapabilities", Some(write(self.capabilities))),
    (
      "authMethods",
      Some(Json::array(self.auth_methods.map(value => write(value)))),
    ),
    ("agentInfo", self.agent_info.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Initialized with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Initialized with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    protocol_version: int_of(
      required(fields, "protocolVersion", path),
      path.add_key("protocolVersion"),
    ).to_int(),
    capabilities: object_member(fields, "agentCapabilities", path).unwrap_or(
      AgentCapabilities::none(),
    ),
    auth_methods: list_member(fields, "authMethods", path, (value, at) => {
      read(value, at)
    }).unwrap_or([]),
    agent_info: object_member(fields, "agentInfo", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Names one of the methods from `initialize`.
#derive(Eq)
pub(all) struct Authenticate {
  method_id : String
  meta : Json?
}

///|
pub extend Authenticate with Eq::{equal, not_equal}

///|
pub extend Authenticate with @json.ToJson::{to_json}

///|
pub impl ToJson for Authenticate with fn to_json(self) {
  json_of([
    ("methodId", Some(Json::string(self.method_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Authenticate with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Authenticate with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    method_id: required_string(fields, "methodId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Removes a session from what `session/list` returns.
#derive(Eq)
pub(all) struct DeleteSession {
  session_id : String
  meta : Json?
}

///|
pub extend DeleteSession with Eq::{equal, not_equal}

///|
pub extend DeleteSession with @json.ToJson::{to_json}

///|
pub impl ToJson for DeleteSession with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend DeleteSession with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for DeleteSession with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Ends a session that is still running.
#derive(Eq)
pub(all) struct CloseSession {
  session_id : String
  meta : Json?
}

///|
pub extend CloseSession with Eq::{equal, not_equal}

///|
pub extend CloseSession with @json.ToJson::{to_json}

///|
pub impl ToJson for CloseSession with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend CloseSession with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for CloseSession with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Picks a mode.
#derive(Eq)
pub(all) struct SetMode {
  session_id : String
  mode_id : String
  meta : Json?
}

///|
pub extend SetMode with Eq::{equal, not_equal}

///|
pub extend SetMode with @json.ToJson::{to_json}

///|
pub impl ToJson for SetMode with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("modeId", Some(Json::string(self.mode_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend SetMode with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SetMode with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    mode_id: required_string(fields, "modeId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Stops whatever turn is running in a session. A notification, so it is never answered.
#derive(Eq)
pub(all) struct Cancel {
  session_id : String
  meta : Json?
}

///|
pub extend Cancel with Eq::{equal, not_equal}

///|
pub extend Cancel with @json.ToJson::{to_json}

///|
pub impl ToJson for Cancel with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Cancel with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Cancel with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    meta: meta_of(fields, path),
  }
}
