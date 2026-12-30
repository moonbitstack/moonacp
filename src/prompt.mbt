// Session listing, prompt turn request/result, and stop reason types.

///|
/// Asks for the sessions the agent remembers.
#derive(Eq)
pub(all) struct ListSessions {
  cwd : String?
  cursor : String?
  meta : Json?
}

///|
pub extend ListSessions with Eq::{equal, not_equal}

///|
pub extend ListSessions with @json.ToJson::{to_json}

///|
pub impl ToJson for ListSessions with fn to_json(self) {
  json_of([
    ("cwd", json_string(self.cwd)),
    ("cursor", json_string(self.cursor)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ListSessions with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ListSessions with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    cwd: string_member(fields, "cwd", path),
    cursor: string_member(fields, "cursor", path),
    meta: meta_of(fields, path),
  }
}

///|
/// One row of `session/list`.
#derive(Eq)
pub(all) struct SessionInfo {
  session_id : String
  cwd : String
  additional_directories : Array[String]?
  title : String?
  updated_at : String?
  meta : Json?
}

///|
pub extend SessionInfo with Eq::{equal, not_equal}

///|
pub extend SessionInfo with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionInfo with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("cwd", Some(Json::string(self.cwd))),
    (
      "additionalDirectories",
      json_list(self.additional_directories, Json::string),
    ),
    ("title", json_string(self.title)),
    ("updatedAt", json_string(self.updated_at)),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionInfo with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionInfo with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    cwd: required_string(fields, "cwd", path),
    additional_directories: list_member(fields, "additionalDirectories", path, (
      value,
      at,
    ) => text_of(value, at)),
    title: string_member(fields, "title", path),
    updated_at: string_member(fields, "updatedAt", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The page of sessions, and the cursor for the next one.
#derive(Eq)
pub(all) struct SessionList {
  sessions : Array[SessionInfo]
  next_cursor : String?
  meta : Json?
}

///|
pub extend SessionList with Eq::{equal, not_equal}

///|
pub extend SessionList with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionList with fn to_json(self) {
  json_of([
    ("sessions", Some(Json::array(self.sessions.map(write)))),
    ("nextCursor", json_string(self.next_cursor)),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionList with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionList with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    sessions: required_objects(fields, "sessions", path),
    next_cursor: string_member(fields, "nextCursor", path),
    meta: meta_of(fields, path),
  }
}

///|
/// One turn of the conversation.
#derive(Eq)
pub(all) struct Prompt {
  session_id : String
  prompt : Array[ContentBlock]
  meta : Json?
}

///|
pub extend Prompt with Eq::{equal, not_equal}

///|
pub extend Prompt with @json.ToJson::{to_json}

///|
pub impl ToJson for Prompt with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("prompt", Some(Json::array(self.prompt.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Prompt with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Prompt with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    prompt: required_list(fields, "prompt", path, (value, at) => read(value, at)),
    meta: meta_of(fields, path),
  }
}

///|
/// Why the agent stopped.
#derive(Eq)
pub(all) enum StopReason {
  EndTurn
  MaxTokens
  MaxTurnRequests
  Refusal
  Cancelled
}

///|
pub extend StopReason with Eq::{equal, not_equal}

///|
pub fn StopReason::to_string(self : StopReason) -> String {
  match self {
    EndTurn => "end_turn"
    MaxTokens => "max_tokens"
    MaxTurnRequests => "max_turn_requests"
    Refusal => "refusal"
    Cancelled => "cancelled"
  }
}

///|
pub fn StopReason::of(name : String) -> StopReason? {
  match name {
    "end_turn" => Some(EndTurn)
    "max_tokens" => Some(MaxTokens)
    "max_turn_requests" => Some(MaxTurnRequests)
    "refusal" => Some(Refusal)
    "cancelled" => Some(Cancelled)
    _ => None
  }
}

///|
pub extend StopReason with @json.ToJson::{to_json}

///|
pub impl ToJson for StopReason with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend StopReason with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for StopReason with fn from_json(json, path) {
  match StopReason::of(text_of(json, path)) {
    Some(reason) => reason
    None => raise want(path, "a stop reason", json)
  }
}

///|
/// The answer to a prompt: why the turn ended.
#derive(Eq)
pub(all) struct PromptResult {
  stop_reason : StopReason
  meta : Json?
}

///|
pub extend PromptResult with Eq::{equal, not_equal}

///|
pub extend PromptResult with @json.ToJson::{to_json}

///|
pub impl ToJson for PromptResult with fn to_json(self) {
  json_of([("stopReason", Some(write(self.stop_reason))), ("_meta", self.meta)])
}

///|
pub extend PromptResult with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PromptResult with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    stop_reason: required_enum(fields, "stopReason", path, StopReason::of),
    meta: meta_of(fields, path),
  }
}
