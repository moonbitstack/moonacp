// Elicitation schema and `@moonmodel`/`@moonschema` typed form validation.

///|
/// The form to render.
#derive(Eq)
pub(all) struct ElicitationSchema {
  properties : Map[String, Field]
  required : Array[String]?
  title : String?
  description : String?
  meta : Json?
}

///|
pub extend ElicitationSchema with Eq::{equal, not_equal}

///|
pub extend ElicitationSchema with @json.ToJson::{to_json}

///|
pub impl ToJson for ElicitationSchema with fn to_json(self) {
  let properties : Map[String, Json] = Map([])
  for entry in self.properties.iter() {
    let (name, field) = entry
    properties[name] = write(field)
  }
  json_of([
    ("type", Some(Json::string("object"))),
    ("title", json_string(self.title)),
    ("description", json_string(self.description)),
    ("properties", Some(Json::object(properties))),
    ("required", json_list(self.required, Json::string)),
    ("_meta", self.meta),
  ])
}

///|
pub extend ElicitationSchema with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for ElicitationSchema with fn from_json(json, path) {
  let fields = expect_object(json, path)
  let properties : Map[String, Field] = Map([])
  match field_of(fields, "properties", path) {
    None => ()
    Some(value) => {
      let at = path.add_key("properties")
      let entries = expect_object(value, at)
      for entry in entries.iter() {
        let (name, field) = entry
        properties[name] = @json.from_json(field, path=at.add_key(name))
      }
    }
  }
  {
    properties,
    required: list_member(fields, "required", path, (value, at) => {
      text_of(value, at)
    }),
    title: string_member(fields, "title", path),
    description: string_member(fields, "description", path),
    meta: meta_of(fields, path),
  }
}

///|
/// Builds an elicitation schema from a `@moonmodel.Model`.
pub fn ElicitationSchema::of_model(
  model : @moonmodel.Model,
) -> ElicitationSchema {
  let properties : Map[String, Field] = Map([])
  for f in model.fields {
    let description = if f.doc == "" { None } else { Some(f.doc) }
    let field : Field = match f.kind {
      @moonmodel.Type::Text =>
        Text({
          title: Some(f.name),
          description,
          min_length: f.check.shortest.map(v => v.to_int64()),
          max_length: f.check.longest.map(v => v.to_int64()),
          pattern: f.check.pattern,
          format: f.check.format.bind(StringFormat::of),
          default: None,
          choices: None,
          titled_choices: None,
          meta: None,
        })
      @moonmodel.Type::Int | @moonmodel.Type::Big =>
        Integer({
          title: Some(f.name),
          description,
          minimum: f.check.least.map(v => v.to_int64()),
          maximum: f.check.most.map(v => v.to_int64()),
          default: None,
          meta: None,
        })
      @moonmodel.Type::Real =>
        Number({
          title: Some(f.name),
          description,
          minimum: f.check.least,
          maximum: f.check.most,
          default: None,
          meta: None,
        })
      @moonmodel.Type::Bool =>
        Boolean({ title: Some(f.name), description, default: None, meta: None, })
      _ =>
        Text({
          title: Some(f.name),
          description,
          min_length: None,
          max_length: None,
          pattern: None,
          format: None,
          default: None,
          choices: None,
          titled_choices: None,
          meta: None,
        })
    }
    properties[f.name] = field
  }
  let req = model.required()
  {
    properties,
    required: if req.is_empty() {
      None
    } else {
      Some(req)
    },
    title: if model.name == "" {
      None
    } else {
      Some(model.name)
    },
    description: if model.doc == "" {
      None
    } else {
      Some(model.doc)
    },
    meta: None,
  }
}

///|
/// Validates `content` against this schema using `@moonschema`.
pub fn ElicitationSchema::validate(
  self : ElicitationSchema,
  content : Json,
) -> Unit raise Refused {
  let compiled = @moonschema.Schema::new(write(self)) catch {
    err => raise Refused::Malformed(reason=err.to_string())
  }
  let faults = compiled.faults(content)
  if !faults.is_empty() {
    raise Refused::Malformed(reason=faults[0].to_string())
  }
}

///|
/// Strongly typed outcome for validated form elicitation.
#derive(Eq)
pub(all) enum ElicitOutcome[T] {
  Accepted(T)
  Declined
  Cancelled
}

///|
/// Decodes an `Answer` after validating against `schema`.
pub fn[T : @json.FromJson] Answer::decode(
  self : Answer,
  schema : ElicitationSchema,
) -> ElicitOutcome[T] raise Refused {
  match self {
    Accept(Some(content)) => {
      let json = Json::object(content)
      schema.validate(json)
      let value : T = read_root(json)
      Accepted(value)
    }
    Accept(None) => raise Refused::Malformed(reason="missing form content")
    Decline => Declined
    Cancel => Cancelled
    Other(action) =>
      raise Refused::Malformed(
        reason="unexpected elicitation action: \{action}",
      )
  }
}
