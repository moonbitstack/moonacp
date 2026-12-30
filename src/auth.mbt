// Authentication method declarations offered during `initialize`.

///|
/// An authentication method the agent offers, one of two shapes tagged by `type` on the wire; the
/// agent-driven one carries no tag.
#derive(Eq)
pub(all) enum AuthMethod {
  Terminal(AuthMethodTerminal)
  Agent(AuthMethodAgent)
}

///|
pub extend AuthMethod with Eq::{equal, not_equal}

///|
/// The client runs a command to authenticate.
#derive(Eq)
pub(all) struct AuthMethodTerminal {
  id : String
  name : String
  description : String?
  args : Array[String]?
  env : Map[String, String]?
  meta : Json?
}

///|
pub extend AuthMethodTerminal with Eq::{equal, not_equal}

///|
pub extend AuthMethodTerminal with @json.ToJson::{to_json}

///|
pub impl ToJson for AuthMethodTerminal with fn to_json(self) {
  json_of([
    ("id", Some(Json::string(self.id))),
    ("name", Some(Json::string(self.name))),
    ("description", json_string(self.description)),
    ("args", json_list(self.args, Json::string)),
    (
      "env",
      self.env.map(env => {
        let out : Map[String, Json] = Map([])
        env.each(fn(key, value) { out[key] = Json::string(value) })
        Json::object(out)
      }),
    ),
    ("_meta", self.meta),
  ])
}

///|
pub extend AuthMethodTerminal with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AuthMethodTerminal with fn from_json(json, path) {
  let fields = expect_object(json, path)
  let env = match field_of(fields, "env", path) {
    None => None
    Some(value) => {
      let values = expect_object(value, path.add_key("env"))
      let out : Map[String, String] = Map([])
      for entry in values.iter() {
        let (key, item) = entry
        out[key] = text_of(item, path.add_key("env").add_key(key))
      }
      Some(out)
    }
  }
  {
    id: required_string(fields, "id", path),
    name: required_string(fields, "name", path),
    description: string_member(fields, "description", path),
    args: list_member(fields, "args", path, (value, at) => text_of(value, at)),
    env,
    meta: meta_of(fields, path),
  }
}

///|
/// The agent runs the flow itself once `authenticate` is called.
#derive(Eq)
pub(all) struct AuthMethodAgent {
  id : String
  name : String
  description : String?
  meta : Json?
}

///|
pub extend AuthMethodAgent with Eq::{equal, not_equal}

///|
pub extend AuthMethodAgent with @json.ToJson::{to_json}

///|
pub impl ToJson for AuthMethodAgent with fn to_json(self) {
  json_of([
    ("id", Some(Json::string(self.id))),
    ("name", Some(Json::string(self.name))),
    ("description", json_string(self.description)),
    ("_meta", self.meta),
  ])
}

///|
pub extend AuthMethodAgent with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AuthMethodAgent with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    id: required_string(fields, "id", path),
    name: required_string(fields, "name", path),
    description: string_member(fields, "description", path),
    meta: meta_of(fields, path),
  }
}

///|
pub extend AuthMethod with @json.ToJson::{to_json}

///|
pub impl ToJson for AuthMethod with fn to_json(self) {
  match self {
    Terminal(terminal) => json_tagged(write(terminal), "type", "terminal")
    Agent(agent) => write(agent)
  }
}

///|
pub extend AuthMethod with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for AuthMethod with fn from_json(json, path) {
  let fields = expect_object(json, path)
  if string_member(fields, "type", path) == Some("terminal") {
    Terminal(read(json, path))
  } else {
    Agent(read(json, path))
  }
}
