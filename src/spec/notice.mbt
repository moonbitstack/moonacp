// Turn cost, context usage, and user-visible notices streamed mid-turn.

///|
/// What the turn cost, in whatever currency the agent bills in.
#derive(Eq)
pub(all) struct Cost {
  amount : Double
  currency : String
  meta : Json?
}

///|
pub extend Cost with Eq::{equal, not_equal}

///|
pub extend Cost with @json.ToJson::{to_json}

///|
pub impl ToJson for Cost with fn to_json(self) {
  json_of([
    ("amount", Some(Json::number(self.amount))),
    ("currency", Some(Json::string(self.currency))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Cost with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Cost with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    amount: float_of(required(fields, "amount", path), path.add_key("amount")),
    currency: required_string(fields, "currency", path),
    meta: meta_of(fields, path),
  }
}

///|
/// How much of the context window the conversation fills.
#derive(Eq)
pub(all) struct Usage {
  used : Int64
  size : Int64
  cost : Cost?
  meta : Json?
}

///|
pub extend Usage with Eq::{equal, not_equal}

///|
pub extend Usage with @json.ToJson::{to_json}

///|
pub impl ToJson for Usage with fn to_json(self) {
  json_of([
    ("used", json_int(Some(self.used))),
    ("size", json_int(Some(self.size))),
    ("cost", self.cost.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Usage with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Usage with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    used: int_of(required(fields, "used", path), path.add_key("used")),
    size: int_of(required(fields, "size", path), path.add_key("size")),
    cost: object_member(fields, "cost", path),
    meta: meta_of(fields, path),
  }
}

///|
/// How loud a notice is. Unknown severities are kept as they came.
#derive(Eq)
pub(all) enum Severity {
  Info
  Warning
  Error
  Other(String)
}

///|
pub extend Severity with Eq::{equal, not_equal}

///|
pub fn Severity::to_string(self : Severity) -> String {
  match self {
    Info => "info"
    Warning => "warning"
    Error => "error"
    Other(name) => name
  }
}

///|
pub fn Severity::of(name : String) -> Severity {
  match name {
    "info" => Info
    "warning" => Warning
    "error" => Error
    other => Other(other)
  }
}

///|
pub extend Severity with @json.ToJson::{to_json}

///|
pub impl ToJson for Severity with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend Severity with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Severity with fn from_json(json, path) {
  Severity::of(text_of(json, path))
}

///|
/// Something to tell the user that is not part of the conversation.
#derive(Eq)
pub(all) struct Notice {
  severity : Severity
  title : String
  description : String?
  meta : Json?
}

///|
pub extend Notice with Eq::{equal, not_equal}

///|
pub extend Notice with @json.ToJson::{to_json}

///|
pub impl ToJson for Notice with fn to_json(self) {
  json_of([
    ("severity", Some(write(self.severity))),
    ("title", Some(Json::string(self.title))),
    ("description", json_string(self.description)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Notice with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Notice with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    severity: required_enum(fields, "severity", path, name => {
      Some(Severity::of(name))
    }),
    title: required_string(fields, "title", path),
    description: string_member(fields, "description", path),
    meta: meta_of(fields, path),
  }
}
