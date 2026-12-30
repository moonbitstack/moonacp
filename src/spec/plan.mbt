// Execution plan types streamed inside session updates.

///|
/// How urgent a plan entry is.
#derive(Eq)
pub(all) enum PlanEntryPriority {
  High
  Medium
  Low
}

///|
pub extend PlanEntryPriority with Eq::{equal, not_equal}

///|
/// The name the priority travels as.
pub fn PlanEntryPriority::to_string(self : PlanEntryPriority) -> String {
  match self {
    High => "high"
    Medium => "medium"
    Low => "low"
  }
}

///|
/// The priority with that name, or `None`.
pub fn PlanEntryPriority::of(name : String) -> PlanEntryPriority? {
  match name {
    "high" => Some(High)
    "medium" => Some(Medium)
    "low" => Some(Low)
    _ => None
  }
}

///|
pub extend PlanEntryPriority with @json.ToJson::{to_json}

///|
pub impl ToJson for PlanEntryPriority with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend PlanEntryPriority with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PlanEntryPriority with fn from_json(json, path) {
  match PlanEntryPriority::of(text_of(json, path)) {
    Some(priority) => priority
    None => raise want(path, "a plan entry priority", json)
  }
}

///|
/// How far a plan entry got.
#derive(Eq)
pub(all) enum PlanEntryStatus {
  Pending
  InProgress
  Completed
}

///|
pub extend PlanEntryStatus with Eq::{equal, not_equal}

///|
/// The name the status travels as.
pub fn PlanEntryStatus::to_string(self : PlanEntryStatus) -> String {
  match self {
    Pending => "pending"
    InProgress => "in_progress"
    Completed => "completed"
  }
}

///|
/// The status with that name, or `None`.
pub fn PlanEntryStatus::of(name : String) -> PlanEntryStatus? {
  match name {
    "pending" => Some(Pending)
    "in_progress" => Some(InProgress)
    "completed" => Some(Completed)
    _ => None
  }
}

///|
pub extend PlanEntryStatus with @json.ToJson::{to_json}

///|
pub impl ToJson for PlanEntryStatus with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend PlanEntryStatus with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PlanEntryStatus with fn from_json(json, path) {
  match PlanEntryStatus::of(text_of(json, path)) {
    Some(status) => status
    None => raise want(path, "a plan entry status", json)
  }
}

///|
/// One step of the agent's plan.
#derive(Eq)
pub(all) struct PlanEntry {
  content : String
  priority : PlanEntryPriority
  status : PlanEntryStatus
  meta : Json?
}

///|
pub extend PlanEntry with Eq::{equal, not_equal}

///|
pub extend PlanEntry with @json.ToJson::{to_json}

///|
pub impl ToJson for PlanEntry with fn to_json(self) {
  json_of([
    ("content", Some(Json::string(self.content))),
    ("priority", Some(write(self.priority))),
    ("status", Some(write(self.status))),
    ("_meta", self.meta),
  ])
}

///|
pub extend PlanEntry with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PlanEntry with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    content: required_string(fields, "content", path),
    priority: required_enum(fields, "priority", path, PlanEntryPriority::of),
    status: required_enum(fields, "status", path, PlanEntryStatus::of),
    meta: meta_of(fields, path),
  }
}

///|
/// The whole plan, replacing whatever came before.
#derive(Eq)
pub(all) struct Plan {
  entries : Array[PlanEntry]
  meta : Json?
}

///|
pub extend Plan with Eq::{equal, not_equal}

///|
pub extend Plan with @json.ToJson::{to_json}

///|
pub impl ToJson for Plan with fn to_json(self) {
  json_of([
    ("entries", Some(Json::array(self.entries.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Plan with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Plan with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    entries: required_objects(fields, "entries", path),
    meta: meta_of(fields, path),
  }
}
