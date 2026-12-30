// Scalar JSON Schema field definitions used by elicitation forms.

///|
/// A string field's format hint.
#derive(Eq)
pub(all) enum StringFormat {
  Email
  Uri
  Date
  DateTime
}

///|
pub extend StringFormat with Eq::{equal, not_equal}

///|
pub fn StringFormat::to_string(self : StringFormat) -> String {
  match self {
    Email => "email"
    Uri => "uri"
    Date => "date"
    DateTime => "date-time"
  }
}

///|
pub fn StringFormat::of(name : String) -> StringFormat? {
  match name {
    "email" => Some(Email)
    "uri" => Some(Uri)
    "date" => Some(Date)
    "date-time" => Some(DateTime)
    _ => None
  }
}

///|
pub extend StringFormat with @json.ToJson::{to_json}

///|
pub impl ToJson for StringFormat with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub extend StringFormat with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for StringFormat with fn from_json(json, path) {
  match StringFormat::of(text_of(json, path)) {
    Some(format) => format
    None => raise want(path, "a string format", json)
  }
}

///|
/// One titled choice of a string field.
#derive(Eq)
pub(all) struct EnumOption {
  value : String
  title : String
  description : String?
  meta : Json?
}

///|
pub extend EnumOption with Eq::{equal, not_equal}

///|
pub extend EnumOption with @json.ToJson::{to_json}

///|
pub impl ToJson for EnumOption with fn to_json(self) {
  json_of([
    ("const", Some(Json::string(self.value))),
    ("title", Some(Json::string(self.title))),
    ("description", json_string(self.description)),
    ("_meta", self.meta),
  ])
}

///|
pub extend EnumOption with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for EnumOption with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    value: required_string(fields, "const", path),
    title: required_string(fields, "title", path),
    description: string_member(fields, "description", path),
    meta: meta_of(fields, path),
  }
}

///|
/// A field the user types into.
#derive(Eq)
pub(all) struct TextField {
  title : String?
  description : String?
  min_length : Int64?
  max_length : Int64?
  pattern : String?
  format : StringFormat?
  default : String?
  choices : Array[String]?
  titled_choices : Array[EnumOption]?
  meta : Json?
}

///|
pub extend TextField with Eq::{equal, not_equal}

///|
pub extend TextField with @json.ToJson::{to_json}

///|
pub impl ToJson for TextField with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("minLength", json_int(self.min_length)),
    ("maxLength", json_int(self.max_length)),
    ("pattern", json_string(self.pattern)),
    ("format", self.format.map(write)),
    ("default", json_string(self.default)),
    ("enum", json_list(self.choices, Json::string)),
    ("oneOf", json_list_of(self.titled_choices)),
    ("_meta", self.meta),
  ])
}

///|
pub extend TextField with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for TextField with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    min_length: int_member(fields, "minLength", path),
    max_length: int_member(fields, "maxLength", path),
    pattern: string_member(fields, "pattern", path),
    format: enum_member(fields, "format", path, StringFormat::of),
    default: string_member(fields, "default", path),
    choices: list_member(fields, "enum", path, (value, at) => text_of(value, at)),
    titled_choices: list_member(fields, "oneOf", path, (value, at) => {
      read(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// A field for a fractional number.
#derive(Eq)
pub(all) struct NumberField {
  title : String?
  description : String?
  minimum : Double?
  maximum : Double?
  default : Double?
  meta : Json?
}

///|
pub extend NumberField with Eq::{equal, not_equal}

///|
pub extend NumberField with @json.ToJson::{to_json}

///|
pub impl ToJson for NumberField with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("minimum", json_float(self.minimum)),
    ("maximum", json_float(self.maximum)),
    ("default", json_float(self.default)),
    ("_meta", self.meta),
  ])
}

///|
pub extend NumberField with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for NumberField with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    minimum: float_member(fields, "minimum", path),
    maximum: float_member(fields, "maximum", path),
    default: float_member(fields, "default", path),
    meta: meta_of(fields, path),
  }
}

///|
/// A field for a whole number.
#derive(Eq)
pub(all) struct IntegerField {
  title : String?
  description : String?
  minimum : Int64?
  maximum : Int64?
  default : Int64?
  meta : Json?
}

///|
pub extend IntegerField with Eq::{equal, not_equal}

///|
pub extend IntegerField with @json.ToJson::{to_json}

///|
pub impl ToJson for IntegerField with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("minimum", json_int(self.minimum)),
    ("maximum", json_int(self.maximum)),
    ("default", json_int(self.default)),
    ("_meta", self.meta),
  ])
}

///|
pub extend IntegerField with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for IntegerField with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    minimum: int_member(fields, "minimum", path),
    maximum: int_member(fields, "maximum", path),
    default: int_member(fields, "default", path),
    meta: meta_of(fields, path),
  }
}

///|
/// A field for yes or no.
#derive(Eq)
pub(all) struct BooleanField {
  title : String?
  description : String?
  default : Bool?
  meta : Json?
}

///|
pub extend BooleanField with Eq::{equal, not_equal}

///|
pub extend BooleanField with @json.ToJson::{to_json}

///|
pub impl ToJson for BooleanField with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("default", json_bool(self.default)),
    ("_meta", self.meta),
  ])
}

///|
pub extend BooleanField with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for BooleanField with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    default: bool_member(fields, "default", path),
    meta: meta_of(fields, path),
  }
}
