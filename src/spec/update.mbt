// What the agent streams back while a prompt runs. One union, fourteen shapes, tagged by
// `sessionUpdate` on the wire.

///|
/// One streamed item of content.
#derive(Eq)
pub(all) struct ContentChunk {
  content : ContentBlock
  message_id : String?
  meta : Json?
}

///|
pub extend ContentChunk with Eq::{equal, not_equal}

///|
pub extend ContentChunk with @json.ToJson::{to_json}

///|
pub impl ToJson for ContentChunk with fn to_json(self) {
  json_of([
    ("content", Some(write(self.content))),
    ("messageId", json_string(self.message_id)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ContentChunk with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ContentChunk with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    content: required_object(fields, "content", path),
    message_id: string_member(fields, "messageId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The session's mode changed.
#derive(Eq)
pub(all) struct ModeChanged {
  current_mode_id : String
  meta : Json?
}

///|
pub extend ModeChanged with Eq::{equal, not_equal}

///|
pub extend ModeChanged with @json.ToJson::{to_json}

///|
pub impl ToJson for ModeChanged with fn to_json(self) {
  json_of([
    ("currentModeId", Some(Json::string(self.current_mode_id))),
    ("_meta", self.meta),
  ])
}

///|
pub extend ModeChanged with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ModeChanged with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    current_mode_id: required_string(fields, "currentModeId", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The session's metadata changed; only the fields that changed are present.
#derive(Eq)
pub(all) struct SessionInfoChanged {
  title : String?
  updated_at : String?
  meta : Json?
}

///|
pub extend SessionInfoChanged with Eq::{equal, not_equal}

///|
pub extend SessionInfoChanged with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionInfoChanged with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("updatedAt", json_string(self.updated_at)),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionInfoChanged with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionInfoChanged with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    updated_at: string_member(fields, "updatedAt", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Everything the agent may tell the client mid-turn, tagged by `sessionUpdate` on the wire.
#derive(Eq)
pub(all) enum SessionUpdate {
  UserMessageChunk(ContentChunk)
  AgentMessageChunk(ContentChunk)
  AgentThoughtChunk(ContentChunk)
  ToolCall(ToolCall)
  ToolCallUpdate(ToolCallUpdate)
  Plan(Plan)
  AvailableCommands(AvailableCommands)
  ModeChanged(ModeChanged)
  ConfigOptionChanged(Array[ConfigOption])
  SessionInfoChanged(SessionInfoChanged)
  Usage(Usage)
  Notice(Notice)
  Compaction(Compaction)
  CompactionSummary(CompactionSummary)
}

///|
pub extend SessionUpdate with Eq::{equal, not_equal}

///|
pub extend SessionUpdate with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionUpdate with fn to_json(self) {
  match self {
    UserMessageChunk(chunk) =>
      json_tagged(write(chunk), "sessionUpdate", "user_message_chunk")
    AgentMessageChunk(chunk) =>
      json_tagged(write(chunk), "sessionUpdate", "agent_message_chunk")
    AgentThoughtChunk(chunk) =>
      json_tagged(write(chunk), "sessionUpdate", "agent_thought_chunk")
    ToolCall(call) => json_tagged(write(call), "sessionUpdate", "tool_call")
    ToolCallUpdate(update) =>
      json_tagged(write(update), "sessionUpdate", "tool_call_update")
    Plan(plan) => json_tagged(write(plan), "sessionUpdate", "plan")
    AvailableCommands(commands) =>
      json_tagged(write(commands), "sessionUpdate", "available_commands_update")
    ModeChanged(change) =>
      json_tagged(write(change), "sessionUpdate", "current_mode_update")
    ConfigOptionChanged(options) =>
      json_tagged(
        json_of([("configOptions", Some(Json::array(options.map(write))))]),
        "sessionUpdate",
        "config_option_update",
      )
    SessionInfoChanged(change) =>
      json_tagged(write(change), "sessionUpdate", "session_info_update")
    Usage(usage) => json_tagged(write(usage), "sessionUpdate", "usage_update")
    Notice(notice) => json_tagged(write(notice), "sessionUpdate", "notice")
    Compaction(compaction) =>
      json_tagged(write(compaction), "sessionUpdate", "compaction_update")
    CompactionSummary(chunk) =>
      json_tagged(write(chunk), "sessionUpdate", "compaction_summary_chunk")
  }
}

///|
pub extend SessionUpdate with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionUpdate with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match required_string(fields, "sessionUpdate", path) {
    "user_message_chunk" => UserMessageChunk(read(json, path))
    "agent_message_chunk" => AgentMessageChunk(read(json, path))
    "agent_thought_chunk" => AgentThoughtChunk(read(json, path))
    "tool_call" => ToolCall(read(json, path))
    "tool_call_update" => ToolCallUpdate(read(json, path))
    "plan" => Plan(read(json, path))
    "available_commands_update" => AvailableCommands(read(json, path))
    "current_mode_update" => ModeChanged(read(json, path))
    "config_option_update" =>
      ConfigOptionChanged(required_objects(fields, "configOptions", path))
    "session_info_update" => SessionInfoChanged(read(json, path))
    "usage_update" => Usage(read(json, path))
    "notice" => Notice(read(json, path))
    "compaction_update" => Compaction(read(json, path))
    "compaction_summary_chunk" => CompactionSummary(read(json, path))
    other =>
      raise @json.JsonDecodeError(
        (path.add_key("sessionUpdate"), "unknown update \{other}"),
      )
  }
}

///|
/// One update as it travels: the session it belongs to and the update itself.
#derive(Eq)
pub(all) struct SessionNotification {
  session_id : String
  update : SessionUpdate
  meta : Json?
}

///|
pub extend SessionNotification with Eq::{equal, not_equal}

///|
pub extend SessionNotification with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionNotification with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("update", Some(write(self.update))),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionNotification with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionNotification with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    update: required_object(fields, "update", path),
    meta: meta_of(fields, path),
  }
}
