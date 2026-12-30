// LSP 3.17 diagnostics, symbols, selection ranges, and editor context attachments.

///|
/// Severity level of an LSP diagnostic.
#derive(Eq)
pub(all) enum LspSeverity {
  Error
  Warning
  Info
  Hint
}

///|
pub extend LspSeverity with Eq::{equal, not_equal}

///|
pub fn LspSeverity::to_string(self : LspSeverity) -> String {
  match self {
    Error => "error"
    Warning => "warning"
    Info => "info"
    Hint => "hint"
  }
}

///|
pub fn LspSeverity::of(name : String) -> LspSeverity? {
  match name {
    "error" => Some(Error)
    "warning" => Some(Warning)
    "info" => Some(Info)
    "hint" => Some(Hint)
    _ => None
  }
}

///|
pub impl ToJson for LspSeverity with fn to_json(self) {
  Json::string(self.to_string())
}

///|
pub impl @json.FromJson for LspSeverity with fn from_json(json, path) {
  match LspSeverity::of(text_of(json, path)) {
    Some(sev) => sev
    None => raise want(path, "an LSP severity", json)
  }
}

///|
/// Zero-based line and UTF-16 character offset matching LSP `Position`.
#derive(Eq)
pub(all) struct LspPosition {
  line : Int32
  character : Int32
}

///|
pub extend LspPosition with Eq::{equal, not_equal}

///|
pub impl ToJson for LspPosition with fn to_json(self) {
  json_of([
    ("line", json_int(Some(self.line.to_int64()))),
    ("character", json_int(Some(self.character.to_int64()))),
  ])
}

///|
pub impl @json.FromJson for LspPosition with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    line: int_of(required(fields, "line", path), path.add_key("line")).to_int(),
    character: int_of(
      required(fields, "character", path),
      path.add_key("character"),
    ).to_int(),
  }
}

///|
/// Half-open span `[start, end)` in a document.
#derive(Eq)
pub(all) struct LspRange {
  start : LspPosition
  end : LspPosition
}

///|
pub extend LspRange with Eq::{equal, not_equal}

///|
pub impl ToJson for LspRange with fn to_json(self) {
  json_of([("start", Some(write(self.start))), ("end", Some(write(self.end)))])
}

///|
pub impl @json.FromJson for LspRange with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    start: required_object(fields, "start", path),
    end: required_object(fields, "end", path),
  }
}

///|
/// Compiler, linter, or type-checker diagnostic attached to a prompt.
#derive(Eq)
pub(all) struct LspDiagnostic {
  uri : String
  range : LspRange
  severity : LspSeverity
  message : String
  source : String?
  code : String?
}

///|
pub extend LspDiagnostic with Eq::{equal, not_equal}

///|
pub impl ToJson for LspDiagnostic with fn to_json(self) {
  json_of([
    ("uri", Some(Json::string(self.uri))),
    ("range", Some(write(self.range))),
    ("severity", Some(write(self.severity))),
    ("message", Some(Json::string(self.message))),
    ("source", json_string(self.source)),
    ("code", json_string(self.code)),
  ])
}

///|
pub impl @json.FromJson for LspDiagnostic with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    uri: required_string(fields, "uri", path),
    range: required_object(fields, "range", path),
    severity: required_enum(fields, "severity", path, LspSeverity::of),
    message: required_string(fields, "message", path),
    source: string_member(fields, "source", path),
    code: string_member(fields, "code", path),
  }
}

///|
/// Document symbol outline item.
#derive(Eq)
pub(all) struct LspSymbol {
  name : String
  kind : String
  detail : String?
  uri : String
  range : LspRange
}

///|
pub extend LspSymbol with Eq::{equal, not_equal}

///|
pub impl ToJson for LspSymbol with fn to_json(self) {
  json_of([
    ("name", Some(Json::string(self.name))),
    ("kind", Some(Json::string(self.kind))),
    ("detail", json_string(self.detail)),
    ("uri", Some(Json::string(self.uri))),
    ("range", Some(write(self.range))),
  ])
}

///|
pub impl @json.FromJson for LspSymbol with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    name: required_string(fields, "name", path),
    kind: required_string(fields, "kind", path),
    detail: string_member(fields, "detail", path),
    uri: required_string(fields, "uri", path),
    range: required_object(fields, "range", path),
  }
}

///|
/// Active editor selection.
#derive(Eq)
pub(all) struct SelectionRange {
  uri : String
  range : LspRange
  text : String?
}

///|
pub extend SelectionRange with Eq::{equal, not_equal}

///|
pub impl ToJson for SelectionRange with fn to_json(self) {
  json_of([
    ("uri", Some(Json::string(self.uri))),
    ("range", Some(write(self.range))),
    ("text", json_string(self.text)),
  ])
}

///|
pub impl @json.FromJson for SelectionRange with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    uri: required_string(fields, "uri", path),
    range: required_object(fields, "range", path),
    text: string_member(fields, "text", path),
  }
}

///|
/// Bundled IDE context attached to a prompt via `_meta["lsp"]` or an embedded resource.
#derive(Eq)
pub(all) struct EditorContext {
  active_uri : String?
  selection : SelectionRange?
  diagnostics : Array[LspDiagnostic]
  symbols : Array[LspSymbol]
}

///|
pub extend EditorContext with Eq::{equal, not_equal}

///|
pub fn EditorContext::empty() -> EditorContext {
  { active_uri: None, selection: None, diagnostics: [], symbols: [], }
}

///|
pub impl ToJson for EditorContext with fn to_json(self) {
  json_of([
    ("activeUri", json_string(self.active_uri)),
    ("selection", self.selection.map(write)),
    ("diagnostics", Some(Json::array(self.diagnostics.map(write)))),
    ("symbols", Some(Json::array(self.symbols.map(write)))),
  ])
}

///|
pub impl @json.FromJson for EditorContext with fn from_json(json, path) {
  let fields = expect_object(json, path)
  {
    active_uri: string_member(fields, "activeUri", path),
    selection: object_member(fields, "selection", path),
    diagnostics: list_member(fields, "diagnostics", path, (value, at) => {
      read(value, at)
    }).unwrap_or([]),
    symbols: list_member(fields, "symbols", path, (value, at) => read(value, at)).unwrap_or([],
    ),
  }
}

///|
/// Encodes this context as a structured ACP content block.
pub fn EditorContext::to_content_block(self : EditorContext) -> ContentBlock {
  let uri = self.active_uri.unwrap_or("acp://editor-context")
  ContentBlock::Resource({
    resource: Resource::Text({
      uri,
      text: @moonjson.dumps(write(self)),
      mime_type: Some("application/json"),
      meta: None,
    }),
    annotations: None,
    meta: None,
  })
}
