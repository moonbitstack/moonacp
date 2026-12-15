// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Collaborative editor-agent document buffer backed by `@text.YataText`
/// CRDT with safe bounded offsets and incremental delta synchronization.
pub struct CollabBuffer {
  uri : String
  text : @text.YataText
}

///|
/// Creates a new `CollabBuffer` for `uri` owned by `replica_id`.
pub fn CollabBuffer::new(
  uri : String,
  replica_id : String,
  initial~ : String = "",
) -> CollabBuffer {
  let text = @text.YataText::new(@crdt_spec.ReplicaId::new(replica_id))
  if !initial.is_empty() {
    text.insert(0, initial)
  }
  { uri, text, }
}

///|
pub fn CollabBuffer::uri(self : CollabBuffer) -> String {
  self.uri
}

///|
pub fn CollabBuffer::content(self : CollabBuffer) -> String {
  self.text.to_string()
}

///|
fn clamp_pos(pos : Int32, max : Int32) -> Int32 {
  if pos < 0 {
    0
  } else if pos > max {
    max
  } else {
    pos
  }
}

///|
/// Inserts `chunk` at character offset `offset`, clamping safely to `[0, len]`.
pub fn CollabBuffer::insert(
  self : CollabBuffer,
  offset : Int32,
  chunk : String,
) -> Unit {
  if chunk.is_empty() {
    return
  }
  let cur_len = self.text.to_string().char_length()
  let pos = clamp_pos(offset, cur_len)
  self.text.insert(pos, chunk)
}

///|
/// Deletes `len` characters starting at `offset`, clamping safely to bounds.
pub fn CollabBuffer::delete(
  self : CollabBuffer,
  offset : Int32,
  len : Int32,
) -> Unit {
  if len <= 0 {
    return
  }
  let cur_len = self.text.to_string().char_length()
  if cur_len <= 0 {
    return
  }
  let pos = clamp_pos(offset, cur_len)
  let avail = cur_len - pos
  if avail <= 0 {
    return
  }
  let n = if len > avail { avail } else { len }
  self.text.delete(pos, n)
}

///|
pub fn CollabBuffer::state_vector(
  self : CollabBuffer,
) -> @crdt_spec.VersionVector {
  self.text.state_vector()
}

///|
pub fn CollabBuffer::delta_since(
  self : CollabBuffer,
  since : @crdt_spec.VersionVector,
) -> Array[@text.YataItem] {
  self.text.delta_since(since)
}

///|
pub fn CollabBuffer::apply_delta(
  self : CollabBuffer,
  items : Array[@text.YataItem],
) -> Unit {
  self.text.apply_delta(items)
}

///|
pub fn CollabBuffer::merge(self : CollabBuffer, other : CollabBuffer) -> Unit {
  self.text.merge(other.text)
}

///|
/// Per-peer session registry of collaborative document buffers keyed by URI.
pub struct CollabSession {
  replica : String
  buffers : Map[String, CollabBuffer]
}

///|
pub fn CollabSession::new(replica_id : String) -> CollabSession {
  { replica: replica_id, buffers: Map([]), }
}

///|
pub fn CollabSession::open(
  self : CollabSession,
  uri : String,
  initial~ : String = "",
) -> CollabBuffer {
  match self.buffers.get(uri) {
    Some(buf) => buf
    None => {
      let buf = CollabBuffer::new(uri, self.replica, initial~)
      self.buffers[uri] = buf
      buf
    }
  }
}

///|
pub fn CollabSession::get(self : CollabSession, uri : String) -> CollabBuffer? {
  self.buffers.get(uri)
}

///|
pub fn CollabSession::uris(self : CollabSession) -> Array[String] {
  let out : Array[String] = []
  for k, _v in self.buffers {
    out.push(k)
  }
  out
}

///|
/// Pulls unseen CRDT operations for `uri` from `other` into `self` and returns
/// the number of operations applied.
pub fn CollabSession::sync_from(
  self : CollabSession,
  other : CollabSession,
  uri : String,
) -> Int32 {
  match other.buffers.get(uri) {
    None => 0
    Some(src) => {
      let dst = self.open(uri)
      let delta = src.delta_since(dst.state_vector())
      let n = delta.length()
      dst.apply_delta(delta)
      n
    }
  }
}

///|
/// Bidirectional delta sync between `self` and `other` for `uri`, returning
/// `(applied_to_self, applied_to_other)`.
pub fn CollabSession::sync_pair(
  self : CollabSession,
  other : CollabSession,
  uri : String,
) -> (Int32, Int32) {
  let a = self.sync_from(other, uri)
  let b = other.sync_from(self, uri)
  (a, b)
}
