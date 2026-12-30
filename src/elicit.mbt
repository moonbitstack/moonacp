// Elicitation requests, scope, and user answers.

///|
/// Which request an elicitation belongs to: a session's turn, or a bare JSON-RPC request.
#derive(Eq)
pub(all) enum ElicitScope {
  OfSession(String, String?)
  OfRequest(Json)
}

///|
pub extend ElicitScope with Eq::{equal, not_equal}

///|
pub extend ElicitScope with @json.ToJson::{to_json}

///|
pub impl ToJson for ElicitScope with fn to_json(self) {
  match self {
    OfSession(session_id, tool_call_id) =>
      json_of([
        ("sessionId", Some(Json::string(session_id))),
        ("toolCallId", json_string(tool_call_id)),
      ])
    OfRequest(request_id) => json_of([("requestId", Some(request_id))])
  }
}

///|
pub extend ElicitScope with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ElicitScope with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match string_member(fields, "sessionId", path) {
    Some(session_id) =>
      OfSession(session_id, string_member(fields, "toolCallId", path))
    None => OfRequest(required(fields, "requestId", path))
  }
}

///|
/// A form for the user to fill in.
#derive(Eq)
pub(all) struct FormRequest {
  message : String
  schema : ElicitationSchema
  scope : ElicitScope
  meta : Json?
}

///|
pub extend FormRequest with Eq::{equal, not_equal}

///|
pub extend FormRequest with @json.ToJson::{to_json}

///|
pub impl ToJson for FormRequest with fn to_json(self) {
  json_tagged(
    merge_json(
      write(self.scope),
      json_of([
        ("message", Some(Json::string(self.message))),
        ("requestedSchema", Some(write(self.schema))),
        ("_meta", self.meta),
      ]),
    ),
    "mode",
    "form",
  )
}

///|
pub extend FormRequest with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for FormRequest with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    message: required_string(fields, "message", path),
    schema: required_object(fields, "requestedSchema", path),
    scope: read(json, path),
    meta: meta_of(fields, path),
  }
}

///|
/// A link the user follows.
#derive(Eq)
pub(all) struct UrlRequest {
  message : String
  elicitation_id : String
  url : String
  scope : ElicitScope
  meta : Json?
}

///|
pub extend UrlRequest with Eq::{equal, not_equal}

///|
pub extend UrlRequest with @json.ToJson::{to_json}

///|
pub impl ToJson for UrlRequest with fn to_json(self) {
  json_tagged(
    merge_json(
      write(self.scope),
      json_of([
        ("message", Some(Json::string(self.message))),
        ("elicitationId", Some(Json::string(self.elicitation_id))),
        ("url", Some(Json::string(self.url))),
        ("_meta", self.meta),
      ]),
    ),
    "mode",
    "url",
  )
}

///|
pub extend UrlRequest with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for UrlRequest with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    message: required_string(fields, "message", path),
    elicitation_id: required_string(fields, "elicitationId", path),
    url: required_string(fields, "url", path),
    scope: read(json, path),
    meta: meta_of(fields, path),
  }
}

///|
/// An ask, tagged by `mode` on the wire.
#derive(Eq)
pub(all) enum Elicitation {
  Form(FormRequest)
  Url(UrlRequest)
}

///|
pub extend Elicitation with Eq::{equal, not_equal}

///|
pub extend Elicitation with @json.ToJson::{to_json}

///|
pub impl ToJson for Elicitation with fn to_json(self) {
  match self {
    Form(request) => write(request)
    Url(request) => write(request)
  }
}

///|
pub extend Elicitation with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Elicitation with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match string_member(fields, "mode", path) {
    Some("form") => Form(read(json, path))
    Some("url") => Url(read(json, path))
    Some(other) =>
      raise @json.JsonDecodeError(
        (path.add_key("mode"), "unknown elicitation \{other}"),
      )
    None => raise @json.JsonDecodeError((path.add_key("mode"), "missing"))
  }
}

///|
/// What the user did with the ask.
#derive(Eq)
pub(all) enum Answer {
  Accept(Map[String, Json]?)
  Decline
  Cancel
  Other(String)
}

///|
pub extend Answer with Eq::{equal, not_equal}

///|
pub extend Answer with @json.ToJson::{to_json}

///|
pub impl ToJson for Answer with fn to_json(self) {
  match self {
    Accept(content) =>
      json_tagged(
        json_of([("content", content.map(Json::object))]),
        "action",
        "accept",
      )
    Decline => json_tagged(Json::empty_object(), "action", "decline")
    Cancel => json_tagged(Json::empty_object(), "action", "cancel")
    Other(action) => json_tagged(Json::empty_object(), "action", action)
  }
}

///|
pub extend Answer with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Answer with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match required_string(fields, "action", path) {
    "accept" =>
      Accept(
        match field_of(fields, "content", path) {
          None => None
          Some(value) => Some(expect_object(value, path.add_key("content")))
        },
      )
    "decline" => Decline
    "cancel" => Cancel
    other => Other(other)
  }
}
