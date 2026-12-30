// Slash commands and context compaction updates streamed mid-turn.

///|
/// The text typed after a command's name, offered to the user as a hint.
#derive(Eq)
pub(all) struct CommandInput {
  hint : String
  meta : Json?
}

///|
pub extend CommandInput with Eq::{equal, not_equal}

///|
pub extend CommandInput with @json.ToJson::{to_json}

///|
pub impl ToJson for CommandInput with fn to_json(self) {
  json_of([("hint", Some(Json::string(self.hint))), ("_meta", self.meta)])
}

///|
pub extend CommandInput with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for CommandInput with fn from_json(json, path) {
  let fields = expect_object(json, path)
  { hint: required_string(fields, "hint", path), meta: meta_of(fields, path), }
}

///|
/// A slash command the user may type.
#derive(Eq)
pub(all) struct AvailableCommand {
  name : String
  description : String
  input : CommandInput?
  meta : Json?
}

///|
pub extend AvailableCommand with Eq::{equal, not_equal}

///|
pub extend AvailableCommand with @json.ToJson::{to_json}

///|
pub impl ToJson for AvailableCommand with fn to_json(self) {
  json_of([
    ("name", Some(Json::string(self.name))),
    ("description", Some(Json::string(self.description))),
    ("input", self.input.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend AvailableCommand with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AvailableCommand with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    name: required_string(fields, "name", path),
    description: required_string(fields, "description", path),
    input: object_member(fields, "input", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The command list, replacing whatever came before.
#derive(Eq)
pub(all) struct AvailableCommands {
  available_commands : Array[AvailableCommand]
  meta : Json?
}

///|
pub extend AvailableCommands with Eq::{equal, not_equal}

///|
pub extend AvailableCommands with @json.ToJson::{to_json}

///|
pub impl ToJson for AvailableCommands with fn to_json(self) {
  json_of([
    ("availableCommands", Some(Json::array(self.available_commands.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend AvailableCommands with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AvailableCommands with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    available_commands: required_objects(fields, "availableCommands", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Where a context compaction got to. Unknown states are kept as they came.
#derive(Eq)
pub(all) enum CompactionStatus {
  InProgress
  Completed
  Failed
  Cancelled
  Other(String)
}

///|
pub extend CompactionStatus with Eq::{equal, not_equal}

///|
/// The name the state travels as.
pub fn CompactionStatus::to_string(self : CompactionStatus) -> String {
  match self {
    InProgress => "in_progress"
    Completed => "completed"
    Failed => "failed"
    Cancelled => "cancelled"
    Other(name) => name
  }
}

///|
/// The state with that name; unknown names are kept as they came.
pub fn CompactionStatus::of(name : String) -> CompactionStatus {
  match name {
    "in_progress" => InProgress
    "completed" => Completed
    "failed" => Failed
    "cancelled" => Cancelled
    other => Other(other)
  }
}

///|
pub extend CompactionStatus with @json.ToJson::{to_json}

///|
pub impl ToJson for CompactionStatus with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend CompactionStatus with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for CompactionStatus with fn from_json(json, path) {
  CompactionStatus::of(text_of(json, path))
}

///|
/// A compaction, created the first time its identifier is seen and updated after that.
#derive(Eq)
pub(all) struct Compaction {
  compaction_id : String
  status : CompactionStatus
  summary : Array[ContentBlock]?
  error : String?
  meta : Json?
}

///|
pub extend Compaction with Eq::{equal, not_equal}

///|
pub extend Compaction with @json.ToJson::{to_json}

///|
pub impl ToJson for Compaction with fn to_json(self) {
  json_of([
    ("compactionId", Some(Json::string(self.compaction_id))),
    ("status", Some(write(self.status))),
    ("summary", json_list_of(self.summary)),
    ("error", json_string(self.error)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Compaction with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Compaction with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    compaction_id: required_string(fields, "compactionId", path),
    status: required_enum(fields, "status", path, name => {
      Some(CompactionStatus::of(name))
    }),
    summary: list_member(fields, "summary", path, (value, at) => read(value, at)),
    error: string_member(fields, "error", path),
    meta: meta_of(fields, path),
  }
}

///|
/// One more block of a compaction's retained summary.
#derive(Eq)
pub(all) struct CompactionSummary {
  compaction_id : String
  content : ContentBlock
  meta : Json?
}

///|
pub extend CompactionSummary with Eq::{equal, not_equal}

///|
pub extend CompactionSummary with @json.ToJson::{to_json}

///|
pub impl ToJson for CompactionSummary with fn to_json(self) {
  json_of([
    ("compactionId", Some(Json::string(self.compaction_id))),
    ("content", Some(write(self.content))),
    ("_meta", self.meta),
  ])
}

///|
pub extend CompactionSummary with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for CompactionSummary with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    compaction_id: required_string(fields, "compactionId", path),
    content: required_object(fields, "content", path),
    meta: meta_of(fields, path),
  }
}
