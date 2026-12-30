// Tests for LSP context, MCP passthrough bridge, checkpoints, typed elicitation, and ErrorClass.

///|
test "EditorContext roundtrips through JSON" {
  let ctx : EditorContext = {
    active_uri: Some("file:///ws/main.mbt"),
    selection: Some({
      uri: "file:///ws/main.mbt",
      range: {
        start: { line: 10, character: 2, },
        end: { line: 12, character: 8, },
      },
      text: Some("let x = 1"),
    }),
    diagnostics: [
      {
        uri: "file:///ws/main.mbt",
        range: {
          start: { line: 10, character: 6, },
          end: { line: 10, character: 7, },
        },
        severity: LspSeverity::Error,
        message: "unused variable",
        source: Some("moonc"),
        code: Some("W0001"),
      },
    ],
    symbols: [
      {
        name: "main",
        kind: "function",
        detail: Some("() -> Unit"),
        uri: "file:///ws/main.mbt",
        range: {
          start: { line: 0, character: 0, },
          end: { line: 20, character: 1, },
        },
      },
    ],
  }
  let encoded = write(ctx)
  let decoded : EditorContext = read_root(encoded)
  assert_true(decoded == ctx)
}

///|
test "MCP passthrough validates safe URIs and converts ResourceLink" {
  let desc : McpResourceDesc = {
    uri: "mcp://docs/guide",
    name: "guide",
    title: Some("Guide"),
    description: None,
    mime_type: Some("text/markdown"),
    size: Some(42L),
  }
  let link = desc.to_link()
  assert_true(McpResourceDesc::of_link(link) == desc)
  assert_true(is_safe_mcp_uri("https://example.com/mcp"))
  assert_true(is_safe_mcp_uri("mcp://docs/guide"))
  assert_true(!is_safe_mcp_uri("javascript:alert(1)"))
  assert_true(!is_safe_mcp_uri("data:text/html,<script>"))
}

///|
test "CheckpointStore saves and rolls back to target turn" {
  let store = CheckpointStore::new()
  store.save(SessionCheckpoint::new("cp-1", "s-1", 1))
  store.save(SessionCheckpoint::new("cp-2", "s-1", 2))
  store.save(SessionCheckpoint::new("cp-3", "s-1", 3))
  assert_eq(store.len(), 3)
  let target = store.rollback_to("s-1", "cp-1")
  assert_true(target is Some(_))
  assert_eq(store.list("s-1").length(), 1)
  assert_true(store.get("cp-2") is None)
}

///|
test "ElicitationSchema::of_model validates form answers" {
  let model = @moonmodel.Model::new("login", [
    @moonmodel.Field::new("user", @moonmodel.Type::Text, required=true),
  ])
  let schema = ElicitationSchema::of_model(model)
  assert_true(schema.properties.contains("user"))
  let good : Answer = Accept(Some({ "user": Json::string("leo") }))
  let decoded : ElicitOutcome[Json] = good.decode(schema)
  assert_true(decoded is Accepted(_))
  let bad : Answer = Accept(Some({}))
  let rejected = try {
    let _ : ElicitOutcome[Json] = bad.decode(schema)
    false
  } catch {
    Refused::Malformed(..) => true
    _ => false
  }
  assert_true(rejected)
}

///|
test "Refused maps to moonward ErrorClass" {
  assert_eq(
    Refused::Malformed(reason="bad").error_class(),
    @moonward.ErrorClass::Refused,
  )
  assert_eq(
    Refused::new(413, "too large").error_class(),
    @moonward.ErrorClass::Exceeded,
  )
  assert_eq(
    Refused::Closed(reason="eof").error_class(),
    @moonward.ErrorClass::Broken,
  )
}
