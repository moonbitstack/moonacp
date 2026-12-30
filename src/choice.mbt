// Multi-select field choices and tagged form field union for elicitation.

///|
/// What a multi-select offers: bare values or titled ones.
#derive(Eq)
pub(all) enum ChoiceItems {
  Values(Array[String])
  Titled(Array[EnumOption])
}

///|
pub extend ChoiceItems with Eq::{equal, not_equal}

///|
pub extend ChoiceItems with @json.ToJson::{to_json}

///|
pub impl ToJson for ChoiceItems with fn to_json(self) {
  match self {
    Values(values) => Json::array(values.map(Json::string))
    Titled(options) => Json::array(options.map(write))
  }
}

///|
/// A field for picking several of a set.
#derive(Eq)
pub(all) struct MultiSelectField {
  title : String?
  description : String?
  min_items : Int64?
  max_items : Int64?
  items : ChoiceItems
  default : Array[String]?
  meta : Json?
}

///|
pub extend MultiSelectField with Eq::{equal, not_equal}

///|
pub extend MultiSelectField with @json.ToJson::{to_json}

///|
pub impl ToJson for MultiSelectField with fn to_json(self) {
  json_of([
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("minItems", json_int(self.min_items)),
    ("maxItems", json_int(self.max_items)),
    ("items", Some(write(self.items))),
    ("default", json_list(self.default, Json::string)),
    ("_meta", self.meta),
  ])
}

///|
pub extend MultiSelectField with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for MultiSelectField with fn from_json(json, path) {
  let fields = expect_object(json, path)
  let items = match field_of(fields, "items", path) {
    None => Values([])
    Some(value) => {
      let at = path.add_key("items")
      if value is Array(entries) &&
        entries.length() > 0 &&
        (match entries[0] {
          Object(entry) => entry.contains("const") || entry.contains("title")
          _ => false
        }) {
        Titled(decode_list(value, at, (item, at) => read(item, at)))
      } else if value is Object(entry) && entry.contains("anyOf") {
        Titled(
          match object_member(entry, "anyOf", at) {
            Some(options) => {
              let options : Array[EnumOption] = options
              options
            }
            None => []
          },
        )
      } else {
        Values(decode_list(value, at, (item, at) => text_of(item, at)))
      }
    }
  }
  {
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    min_items: int_member(fields, "minItems", path),
    max_items: int_member(fields, "maxItems", path),
    items,
    default: list_member(fields, "default", path, (value, at) => {
      text_of(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// One field of a form, tagged by `type` on the wire.
#derive(Eq)
pub(all) enum Field {
  Text(TextField)
  Number(NumberField)
  Integer(IntegerField)
  Boolean(BooleanField)
  MultiSelect(MultiSelectField)
  Other(Json)
}

///|
pub extend Field with Eq::{equal, not_equal}

///|
pub extend Field with @json.ToJson::{to_json}

///|
pub impl ToJson for Field with fn to_json(self) {
  match self {
    Text(field) => json_tagged(write(field), "type", "string")
    Number(field) => json_tagged(write(field), "type", "number")
    Integer(field) => json_tagged(write(field), "type", "integer")
    Boolean(field) => json_tagged(write(field), "type", "boolean")
    MultiSelect(field) => json_tagged(write(field), "type", "array")
    Other(json) => json
  }
}

///|
pub extend Field with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for Field with fn from_json(json, path) {
  let fields = expect_object(json, path)
  match string_member(fields, "type", path) {
    Some("string") => Text(read(json, path))
    Some("number") => Number(read(json, path))
    Some("integer") => Integer(read(json, path))
    Some("boolean") => Boolean(read(json, path))
    Some("array") => MultiSelect(read(json, path))
    _ => Other(json)
  }
}
