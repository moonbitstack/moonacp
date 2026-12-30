// Core prompt and message content blocks.

///|
/// Who a piece of content is for.
#derive(Eq)
pub(all) enum Role {
  Assistant
  User
}

///|
pub extend Role with Eq::{equal, not_equal}

///|
/// The name the role travels as.
pub fn Role::to_string(self : Role) -> String {
  match self {
    Assistant => "assistant"
    User => "user"
  }
}

///|
/// The role with that name, or `None`.
pub fn Role::of(name : String) -> Role? {
  match name {
    "assistant" => Some(Assistant)
    "user" => Some(User)
    _ => None
  }
}

///|
pub extend Role with @json.ToJson::{to_json}

///|
pub impl ToJson for Role with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend Role with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Role with fn from_json(json, path) {
  match Role::of(text_of(json, path)) {
    Some(role) => role
    None => raise want(path, "a role", json)
  }
}

///|
/// Hints for how a client shows a piece of content.
#derive(Eq)
pub(all) struct Annotations {
  audience : Array[Role]?
  last_modified : String?
  priority : Double?
  meta : Json?
}

///|
pub extend Annotations with Eq::{equal, not_equal}

///|
pub extend Annotations with @json.ToJson::{to_json}

///|
pub impl ToJson for Annotations with fn to_json(self) {
  json_of([
    ("audience", json_list_of(self.audience)),
    ("lastModified", json_string(self.last_modified)),
    ("priority", json_float(self.priority)),
    ("_meta", self.meta),
  ])
}

///|
pub extend Annotations with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Annotations with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    audience: list_member(fields, "audience", path, (value, at) => {
      read(value, at)
    }),
    last_modified: string_member(fields, "lastModified", path),
    priority: float_member(fields, "priority", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Text the model reads or writes.
#derive(Eq)
pub(all) struct TextContent {
  text : String
  annotations : Annotations?
  meta : Json?
}

///|
pub extend TextContent with Eq::{equal, not_equal}

///|
pub extend TextContent with @json.ToJson::{to_json}

///|
pub impl ToJson for TextContent with fn to_json(self) {
  json_of([
    ("text", Some(Json::string(self.text))),
    ("annotations", self.annotations.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend TextContent with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for TextContent with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    text: required_string(fields, "text", path),
    annotations: object_member(fields, "annotations", path),
    meta: meta_of(fields, path),
  }
}

///|
/// An image, base64 in `data`.
#derive(Eq)
pub(all) struct ImageContent {
  data : String
  mime_type : String
  uri : String?
  annotations : Annotations?
  meta : Json?
}

///|
pub extend ImageContent with Eq::{equal, not_equal}

///|
pub extend ImageContent with @json.ToJson::{to_json}

///|
pub impl ToJson for ImageContent with fn to_json(self) {
  json_of([
    ("data", Some(Json::string(self.data))),
    ("mimeType", Some(Json::string(self.mime_type))),
    ("uri", json_string(self.uri)),
    ("annotations", self.annotations.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ImageContent with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ImageContent with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    data: required_string(fields, "data", path),
    mime_type: required_string(fields, "mimeType", path),
    uri: string_member(fields, "uri", path),
    annotations: object_member(fields, "annotations", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Audio, base64 in `data`.
#derive(Eq)
pub(all) struct AudioContent {
  data : String
  mime_type : String
  annotations : Annotations?
  meta : Json?
}

///|
pub extend AudioContent with Eq::{equal, not_equal}

///|
pub extend AudioContent with @json.ToJson::{to_json}

///|
pub impl ToJson for AudioContent with fn to_json(self) {
  json_of([
    ("data", Some(Json::string(self.data))),
    ("mimeType", Some(Json::string(self.mime_type))),
    ("annotations", self.annotations.map(write)),
    ("_meta", self.meta),
  ])
}

///|
pub extend AudioContent with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AudioContent with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    data: required_string(fields, "data", path),
    mime_type: required_string(fields, "mimeType", path),
    annotations: object_member(fields, "annotations", path),
    meta: meta_of(fields, path),
  }
}

///|
/// One displayable piece of a prompt or of a tool's output, tagged by `type` on the wire.
#derive(Eq)
pub(all) enum ContentBlock {
  Text(TextContent)
  Image(ImageContent)
  Audio(AudioContent)
  ResourceLink(ResourceLink)
  Resource(EmbeddedResource)
}

///|
pub extend ContentBlock with Eq::{equal, not_equal}

///|
pub extend ContentBlock with @json.ToJson::{to_json}

///|
pub impl ToJson for ContentBlock with fn to_json(self) {
  match self {
    Text(content) => json_tagged(write(content), "type", "text")
    Image(content) => json_tagged(write(content), "type", "image")
    Audio(content) => json_tagged(write(content), "type", "audio")
    ResourceLink(content) =>
      json_tagged(write(content), "type", "resource_link")
    Resource(content) => json_tagged(write(content), "type", "resource")
  }
}

///|
pub extend ContentBlock with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ContentBlock with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match required_string(fields, "type", path) {
    "text" => Text(read(json, path))
    "image" => Image(read(json, path))
    "audio" => Audio(read(json, path))
    "resource_link" => ResourceLink(read(json, path))
    "resource" => Resource(read(json, path))
    other =>
      raise @json.JsonDecodeError(
        (path.add_key("type"), "unknown content block \{other}"),
      )
  }
}

///|
/// A standard content block wrapped for a tool call's output.
#derive(Eq)
pub(all) struct Content {
  content : ContentBlock
  meta : Json?
}

///|
pub extend Content with Eq::{equal, not_equal}

///|
pub extend Content with @json.ToJson::{to_json}

///|
pub impl ToJson for Content with fn to_json(self) {
  json_of([("content", Some(write(self.content))), ("_meta", self.meta)])
}

///|
pub extend Content with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Content with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    content: required_object(fields, "content", path),
    meta: meta_of(fields, path),
  }
}
