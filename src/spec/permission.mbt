// Permission request options and user outcome types.

///|
/// What choosing an option means, so a client can group the buttons.
#derive(Eq)
pub(all) enum PermissionOptionKind {
  AllowOnce
  AllowAlways
  RejectOnce
  RejectAlways
}

///|
pub extend PermissionOptionKind with Eq::{equal, not_equal}

///|
/// The name the option kind travels as.
pub fn PermissionOptionKind::to_string(self : PermissionOptionKind) -> String {
  match self {
    AllowOnce => "allow_once"
    AllowAlways => "allow_always"
    RejectOnce => "reject_once"
    RejectAlways => "reject_always"
  }
}

///|
/// The option kind with that name, or `None`.
pub fn PermissionOptionKind::of(name : String) -> PermissionOptionKind? {
  match name {
    "allow_once" => Some(AllowOnce)
    "allow_always" => Some(AllowAlways)
    "reject_once" => Some(RejectOnce)
    "reject_always" => Some(RejectAlways)
    _ => None
  }
}

///|
pub extend PermissionOptionKind with @json.ToJson::{to_json}

///|
pub impl ToJson for PermissionOptionKind with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend PermissionOptionKind with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PermissionOptionKind with fn from_json(json, path) {
  match PermissionOptionKind::of(text_of(json, path)) {
    Some(kind) => kind
    None => raise want(path, "a permission option kind", json)
  }
}

///|
/// One button in a permission prompt.
#derive(Eq)
pub(all) struct PermissionOption {
  option_id : String
  name : String
  kind : PermissionOptionKind
  meta : Json?
}

///|
pub extend PermissionOption with Eq::{equal, not_equal}

///|
pub extend PermissionOption with @json.ToJson::{to_json}

///|
pub impl ToJson for PermissionOption with fn to_json(self) {
  json_of([
    ("optionId", Some(Json::string(self.option_id))),
    ("name", Some(Json::string(self.name))),
    ("kind", Some(write(self.kind))),
    ("_meta", self.meta),
  ])
}

///|
pub extend PermissionOption with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for PermissionOption with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    option_id: required_string(fields, "optionId", path),
    name: required_string(fields, "name", path),
    kind: required_enum(fields, "kind", path, PermissionOptionKind::of),
    meta: meta_of(fields, path),
  }
}

///|
/// The ask the agent makes: run this tool call, and here is what the user may choose.
#derive(Eq)
pub(all) struct Permission {
  tool_call : ToolCallUpdate
  options : Array[PermissionOption]
  meta : Json?
}

///|
pub extend Permission with Eq::{equal, not_equal}

///|
pub extend Permission with @json.ToJson::{to_json}

///|
pub impl ToJson for Permission with fn to_json(self) {
  json_of([
    ("toolCall", Some(write(self.tool_call))),
    ("options", Some(Json::array(self.options.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend Permission with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Permission with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    tool_call: required_object(fields, "toolCall", path),
    options: required_objects(fields, "options", path),
    meta: meta_of(fields, path),
  }
}

///|
/// What came back: one option chosen, or the ask dismissed.
#derive(Eq)
pub(all) enum Outcome {
  Selected(String)
  Cancelled
}

///|
pub extend Outcome with Eq::{equal, not_equal}

///|
pub extend Outcome with @json.ToJson::{to_json}

///|
pub impl ToJson for Outcome with fn to_json(self) {
  match self {
    Selected(option_id) =>
      json_tagged(
        json_of([("optionId", Some(Json::string(option_id)))]),
        "outcome",
        "selected",
      )
    Cancelled => json_tagged(Json::empty_object(), "outcome", "cancelled")
  }
}

///|
pub extend Outcome with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Outcome with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match required_string(fields, "outcome", path) {
    "selected" => Selected(required_string(fields, "optionId", path))
    "cancelled" => Cancelled
    other =>
      raise @json.JsonDecodeError(
        (path.add_key("outcome"), "unknown outcome \{other}"),
      )
  }
}
