// Session mode definitions and session start/config option response wrappers.

///|
/// One mode the agent can work in.
#derive(Eq)
pub(all) struct SessionMode {
  id : String
  name : String
  description : String?
  meta : Json?
}

///|
pub extend SessionMode with Eq::{equal, not_equal}

///|
pub extend SessionMode with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionMode with fn to_json(self) {
  json_of([
    ("id", Some(Json::string(self.id))),
    ("name", Some(Json::string(self.name))),
    ("description", json_string(self.description)),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionMode with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionMode with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    id: required_string(fields, "id", path),
    name: required_string(fields, "name", path),
    description: string_member(fields, "description", path),
    meta: meta_of(fields, path),
  }
}

///|
/// The modes on offer and the one in force.
#derive(Eq)
pub(all) struct SessionModes {
  current_mode_id : String
  available_modes : Array[SessionMode]
  meta : Json?
}

///|
pub extend SessionModes with Eq::{equal, not_equal}

///|
pub extend SessionModes with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionModes with fn to_json(self) {
  json_of([
    ("currentModeId", Some(Json::string(self.current_mode_id))),
    ("availableModes", Some(Json::array(self.available_modes.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionModes with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionModes with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    current_mode_id: required_string(fields, "currentModeId", path),
    available_modes: required_objects(fields, "availableModes", path),
    meta: meta_of(fields, path),
  }
}

///|
/// What `session/new` and its siblings answer with.
#derive(Eq)
pub(all) struct SessionStarted {
  session_id : String
  modes : SessionModes?
  config_options : Array[ConfigOption]?
  meta : Json?
}

///|
pub extend SessionStarted with Eq::{equal, not_equal}

///|
pub extend SessionStarted with @json.ToJson::{to_json}

///|
pub impl ToJson for SessionStarted with fn to_json(self) {
  json_of([
    ("sessionId", Some(Json::string(self.session_id))),
    ("modes", self.modes.map(write)),
    ("configOptions", json_list_of(self.config_options)),
    ("_meta", self.meta),
  ])
}

///|
pub extend SessionStarted with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SessionStarted with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    session_id: required_string(fields, "sessionId", path),
    modes: object_member(fields, "modes", path),
    config_options: list_member(fields, "configOptions", path, (value, at) => {
      read(value, at)
    }),
    meta: meta_of(fields, path),
  }
}

///|
/// The whole option list after one of them changed.
#derive(Eq)
pub(all) struct SetConfigOptions {
  config_options : Array[ConfigOption]
  meta : Json?
}

///|
pub extend SetConfigOptions with Eq::{equal, not_equal}

///|
pub extend SetConfigOptions with @json.ToJson::{to_json}

///|
pub impl ToJson for SetConfigOptions with fn to_json(self) {
  json_of([
    ("configOptions", Some(Json::array(self.config_options.map(write)))),
    ("_meta", self.meta),
  ])
}

///|
pub extend SetConfigOptions with @json.FromJson::{from_json}

///|
pub impl @json.FromJson for SetConfigOptions with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    config_options: required_objects(fields, "configOptions", path),
    meta: meta_of(fields, path),
  }
}
