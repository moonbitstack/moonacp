// Tests for workspace Unified Diff, patch application, atomic EditTx, TerminalBuffer, and PermissionGate.

///|
test "unified diff and patch apply roundtrip" {
  let old_text = "line1\nline2\nline3\nline4\n"
  let new_text = "line1\nchanged\nline3\nline4\n"
  let diff = unified_diff("src/a.mbt", old_text, new_text)
  assert_eq(diff.hunks.length(), 1)
  let rendered = diff.render()
  assert_true(rendered.contains("--- a/src/a.mbt"))
  assert_true(rendered.contains("+++ b/src/a.mbt"))
  assert_true(rendered.contains("-line2"))
  assert_true(rendered.contains("+changed"))
  let patched = apply_patch(old_text, diff.hunks)
  assert_eq(patched, new_text)
}

///|
test "patch apply rejects overlapping hunks" {
  let h1 : DiffHunk = {
    old_start: 1,
    old_len: 3,
    new_start: 1,
    new_len: 3,
    lines: [],
  }
  let h2 : DiffHunk = {
    old_start: 2,
    old_len: 2,
    new_start: 2,
    new_len: 2,
    lines: [],
  }
  assert_true(!hunks_non_overlapping([h1, h2]))
}

///|
test "EditTx stages preview commits and detects concurrent conflict" {
  let fs = @vfs.MemFs::new()
  fs.mkdir("/ws")
  fs.write("/ws/a.txt", @utf8.encode("alpha"))
  fs.write("/ws/b.txt", @utf8.encode("beta"))
  let tx = EditTx::new(fs, "/ws")
  tx.stage("a.txt", "alpha-2")
  tx.stage("b.txt", "beta-2")
  assert_eq(tx.preview().length(), 2)
  tx.commit()
  assert_eq(@utf8.decode_lossy(fs.read("/ws/a.txt")), "alpha-2")
  assert_eq(@utf8.decode_lossy(fs.read("/ws/b.txt")), "beta-2")
  // Explicit rollback restores original baselines.
  tx.rollback()
  assert_eq(@utf8.decode_lossy(fs.read("/ws/a.txt")), "alpha")
  assert_eq(@utf8.decode_lossy(fs.read("/ws/b.txt")), "beta")
  // Concurrent modification causes conflict and leaves both files untouched.
  let tx2 = EditTx::new(fs, "/ws")
  tx2.stage("a.txt", "alpha-3")
  tx2.stage("b.txt", "beta-3")
  fs.write("/ws/b.txt", @utf8.encode("external-change"))
  let conflicted = try {
    tx2.commit()
    false
  } catch {
    PatchError::Conflict(path="b.txt", ..) => true
    _ => false
  }
  assert_true(conflicted)
  assert_eq(@utf8.decode_lossy(fs.read("/ws/a.txt")), "alpha")
  assert_eq(@utf8.decode_lossy(fs.read("/ws/b.txt")), "external-change")
}

///|
test "EditTx blocks path escape outside workspace root" {
  let fs = @vfs.MemFs::new()
  fs.mkdir("/ws")
  let tx = EditTx::new(fs, "/ws")
  let escaped = try {
    tx.stage("../etc/passwd", "nope")
    false
  } catch {
    PatchError::Escape(..) => true
    _ => false
  }
  assert_true(escaped)
}

///|
test "TerminalBuffer enforces ring buffer byte limit and truncated flag" {
  let buf = TerminalBuffer::new(limit=5)
  buf.push_text("abc")
  assert_eq(buf.byte_len(), 3)
  assert_true(!buf.is_truncated())
  buf.push_text("defg")
  assert_eq(buf.byte_len(), 5)
  assert_true(buf.is_truncated())
  buf.finish(exit_code=0L)
  let snap = buf.snapshot()
  assert_eq(snap.output, "cdefg")
  assert_true(snap.truncated)
  assert_true(
    snap.exit_status ==
    Some(@moonacp.ExitStatus::{ exit_code: Some(0L), signal: None, meta: None, }),
  )
}

///|
test "PermissionGate enforces DenyAlways over AllowSession and AllowOnce" {
  let gate = PermissionGate::new(rules=[
    {
      kind: Some(@moonacp.ToolKind::Execute),
      path_glob: None,
      command_prefix: Some("rm -rf"),
      decision: PolicyDecision::DenyAlways,
    },
    {
      kind: Some(@moonacp.ToolKind::Execute),
      path_glob: None,
      command_prefix: Some("rm"),
      decision: PolicyDecision::AllowSession,
    },
    {
      kind: Some(@moonacp.ToolKind::Edit),
      path_glob: Some("src/*.mbt"),
      command_prefix: None,
      decision: PolicyDecision::AllowOnce,
    },
  ])
  assert_true(
    gate.evaluate(kind=@moonacp.ToolKind::Execute, command="rm -rf /") ==
    PolicyDecision::DenyAlways,
  )
  assert_true(
    gate.evaluate(kind=@moonacp.ToolKind::Execute, command="rm temp.txt") ==
    PolicyDecision::AllowSession,
  )
  assert_true(
    gate.evaluate(kind=@moonacp.ToolKind::Edit, path="src/main.mbt") ==
    PolicyDecision::AllowOnce,
  )
  assert_true(
    gate.evaluate(kind=@moonacp.ToolKind::Delete, path="README.md") ==
    PolicyDecision::AskUser,
  )
}
