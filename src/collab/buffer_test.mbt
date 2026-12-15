// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "CollabBuffer 3-replica concurrent edits converge regardless of delivery order" {
  let ed = @collab.CollabBuffer::new("file:///main.mbt", "editor")
  let ag1 = @collab.CollabBuffer::new("file:///main.mbt", "agent-1")
  let ag2 = @collab.CollabBuffer::new("file:///main.mbt", "agent-2")

  ed.insert(0, "fn main() {}")
  // Sync base to both agents
  let init_delta = ed.delta_since(ag1.state_vector())
  ag1.apply_delta(init_delta)
  ag2.apply_delta(init_delta)

  // Concurrent edits at different offsets
  ed.insert(0, "// 文档\n")
  ag1.insert(10, "\n  println(\"hi\")\n")
  ag2.insert(12, " // end")

  let d_ed = ed.delta_since(@crdt_spec.VersionVector::new())
  let d_1 = ag1.delta_since(@crdt_spec.VersionVector::new())
  let d_2 = ag2.delta_since(@crdt_spec.VersionVector::new())

  // Deliver in different orders + duplicate delivery for idempotence
  ed.apply_delta(d_2)
  ed.apply_delta(d_1)
  ed.apply_delta(d_1)

  ag1.apply_delta(d_ed)
  ag1.apply_delta(d_2)

  ag2.apply_delta(d_1)
  ag2.apply_delta(d_ed)

  assert_eq(ed.content(), ag1.content())
  assert_eq(ag1.content(), ag2.content())
  assert_true(ed.content().contains("文档"))
  assert_true(ed.content().contains("println(\"hi\")"))
}

///|
test "CollabBuffer clamps out-of-range offsets and CollabSession sync_pair converges" {
  let s1 = @collab.CollabSession::new("editor")
  let s2 = @collab.CollabSession::new("agent")
  let b1 = s1.open("file:///lib.mbt", initial="abc")
  b1.insert(-10, "0")
  b1.insert(999, "z")
  b1.delete(-5, 1)
  b1.delete(100, 5)
  assert_eq(b1.content(), "abcz")

  let (applied1, applied2) = s2.sync_pair(s1, "file:///lib.mbt")
  assert_true(applied1 > 0)
  assert_true(applied2 >= 0)
  assert_eq(s2.get("file:///lib.mbt").unwrap().content(), "abcz")
  assert_eq(s1.get("file:///lib.mbt").unwrap().content(), "abcz")
  assert_eq(s1.uris().length(), 1)
}
