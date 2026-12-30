// Client capability declarations sent during `initialize`.

///|
/// Files the client lets the agent read and write on its behalf.
#derive(Eq)
pub(all) struct FileSystemCapabilities {
  read_text_file : Bool
  write_text_file : Bool
  meta : Json?
}

///|
pub extend FileSystemCapabilities with Eq::{equal, not_equal}

///|
pub fn FileSystemCapabilities::none() -> FileSystemCapabilities {
  { read_text_file: false, write_text_file: false, meta: None, }
}

///|
pub extend FileSystemCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for FileSystemCapabilities with fn to_json(self) {
  json_of([
    ("readTextFile", json_bool(true_or_none(self.read_text_file))),
    ("writeTextFile", json_bool(true_or_none(self.write_text_file))),
    ("_meta", self.meta),
  ])
}

///|
pub extend FileSystemCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for FileSystemCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    read_text_file: bool_member(fields, "readTextFile", path).unwrap_or(false),
    write_text_file: bool_member(fields, "writeTextFile", path).unwrap_or(false),
    meta: meta_of(fields, path),
  }
}

///|
/// Whether the client runs terminal commands for the agent.
#derive(Eq)
pub(all) struct ClientAuthCapabilities {
  terminal : Bool
  meta : Json?
}

///|
pub extend ClientAuthCapabilities with Eq::{equal, not_equal}

///|
pub fn ClientAuthCapabilities::none() -> ClientAuthCapabilities {
  { terminal: false, meta: None, }
}

///|
pub extend ClientAuthCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for ClientAuthCapabilities with fn to_json(self) {
  json_of([
    ("terminal", json_bool(true_or_none(self.terminal))),
    ("_meta", self.meta),
  ])
}

///|
pub extend ClientAuthCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ClientAuthCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    terminal: bool_member(fields, "terminal", path).unwrap_or(false),
    meta: meta_of(fields, path),
  }
}

///|
/// The client's support for supplementary session features.
#derive(Eq)
pub(all) struct ClientSessionCapabilities {
  compaction : Bool
  config_options : Bool
  booleans : Bool
  notices : Bool
  meta : Json?
}

///|
pub extend ClientSessionCapabilities with Eq::{equal, not_equal}

///|
pub fn ClientSessionCapabilities::none() -> ClientSessionCapabilities {
  {
    compaction: false,
    config_options: false,
    booleans: false,
    notices: false,
    meta: None,
  }
}

///|
pub extend ClientSessionCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for ClientSessionCapabilities with fn to_json(self) {
  json_of([
    ("compaction", presence(self.compaction)),
    (
      "configOptions",
      if self.config_options {
        Some(json_of([("boolean", presence(self.booleans))]))
      } else {
        None
      },
    ),
    ("notices", presence(self.notices)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ClientSessionCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ClientSessionCapabilities with fn from_json(
  json,
  path,
) {
  let fields = expect_object(json, path)
  let booleans = match field_of(fields, "configOptions", path) {
    None => false
    Some(value) =>
      presence_of(
        expect_object(value, path.add_key("configOptions")),
        "boolean",
      )
  }
  {
    compaction: presence_of(fields, "compaction"),
    config_options: fields.contains("configOptions"),
    booleans,
    notices: presence_of(fields, "notices"),
    meta: meta_of(fields, path),
  }
}

///|
/// Elicitation kinds the client can show.
#derive(Eq)
pub(all) struct ElicitationCapabilities {
  form : Bool
  url : Bool
  meta : Json?
}

///|
pub extend ElicitationCapabilities with Eq::{equal, not_equal}

///|
pub fn ElicitationCapabilities::none() -> ElicitationCapabilities {
  { form: false, url: false, meta: None, }
}

///|
pub extend ElicitationCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for ElicitationCapabilities with fn to_json(self) {
  json_of([
    ("form", presence(self.form)),
    ("url", presence(self.url)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ElicitationCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ElicitationCapabilities with fn from_json(
  json,
  path,
) {
  let fields = expect_object(json, path)
  {
    form: presence_of(fields, "form"),
    url: presence_of(fields, "url"),
    meta: meta_of(fields, path),
  }
}

///|
/// Everything the client says it can do, sent with `initialize`.
#derive(Eq)
pub(all) struct ClientCapabilities {
  fs : FileSystemCapabilities
  terminal : Bool
  session : ClientSessionCapabilities?
  auth : ClientAuthCapabilities?
  elicitation : ElicitationCapabilities?
  meta : Json?
}

///|
pub extend ClientCapabilities with Eq::{equal, not_equal}

///|
pub fn ClientCapabilities::none() -> ClientCapabilities {
  {
    fs: FileSystemCapabilities::none(),
    terminal: false,
    session: None,
    auth: None,
    elicitation: None,
    meta: None,
  }
}

///|
pub extend ClientCapabilities with @json.ToJson::{to_json}

///|
pub impl ToJson for ClientCapabilities with fn to_json(self) {
  json_of([
    ("fs", Some(write(self.fs))),
    ("terminal", json_bool(true_or_none(self.terminal))),
    ("session", self.session.map(write)),
    ("auth", self.auth.map(write)),
    ("elicitation", self.elicitation.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ClientCapabilities with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ClientCapabilities with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    fs: object_member(fields, "fs", path).unwrap_or(
      FileSystemCapabilities::none(),
    ),
    terminal: bool_member(fields, "terminal", path).unwrap_or(false),
    session: object_member(fields, "session", path),
    auth: object_member(fields, "auth", path),
    elicitation: object_member(fields, "elicitation", path),
    meta: meta_of(fields, path),
  }
}
