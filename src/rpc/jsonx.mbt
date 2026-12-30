// Minimal JSON helpers shared by the session peer handlers.

///|
fn json_of(pairs : Array[(String, Json?)]) -> Json {
  let out : Map[String, Json] = Map([])
  for pair in pairs {
    let (key, value) = pair
    if value is Some(value) {
      out[key] = value
    }
  }
  Json::object(out)
}

///|
fn merge_json(base : Json, payload : Json) -> Json {
  let fields = match base {
    Object(fields) => fields
    _ => Map([])
  }
  if payload is Object(payload) {
    payload.each(fn(key, value) { fields[key] = value })
  }
  Json::object(fields)
}

///|
fn json_string(value : String?) -> Json? {
  value.map(Json::string)
}

///|
fn json_int(value : Int64?) -> Json? {
  value.map(value => Json::number(value.to_double(), repr=value.to_string()))
}

///|
fn[A] json_list(values : Array[A]?, write : (A) -> Json) -> Json? {
  guard values is Some(values) else { return None }
  Some(Json::array(values.map(write)))
}

///|
fn[A : @json.ToJson] json_list_of(values : Array[A]?) -> Json? {
  json_list(values, value => write(value))
}

///|
fn[A : @json.ToJson] write(value : A) -> Json {
  @json.ToJson::to_json(value)
}

///|
fn[A : @json.FromJson] read_root(json : Json) -> A raise @spec.Refused {
  @json.from_json(json) catch {
    @json.JsonDecodeError((path, reason)) =>
      raise @spec.Refused::Malformed(reason="\{path}: \{reason}")
  }
}
