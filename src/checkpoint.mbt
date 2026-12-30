// Session checkpoints binding turn index, compaction anchor, CRDT vector, and VFS snapshots.

///|
/// A point-in-time snapshot of a session and its associated workspace files.
#derive(Eq)
pub(all) struct SessionCheckpoint {
  id : String
  session_id : String
  turn_index : Int32
  compaction_id : String?
  crdt_vector : Bytes?
  files : Map[String, Bytes]
  meta : Json?
}

///|
pub extend SessionCheckpoint with Eq::{equal, not_equal}

///|
/// Creates a new checkpoint snapshot.
pub fn SessionCheckpoint::new(
  id : String,
  session_id : String,
  turn_index : Int32,
  compaction_id? : String,
  crdt_vector? : Bytes,
  files? : Map[String, Bytes],
  meta? : Json,
) -> SessionCheckpoint {
  {
    id,
    session_id,
    turn_index,
    compaction_id,
    crdt_vector,
    files: files.unwrap_or(Map([])),
    meta,
  }
}

///|
/// In-memory checkpoint history supporting save, lookup, and rollback truncation.
pub struct CheckpointStore {
  entries : Array[SessionCheckpoint]
}

///|
pub fn CheckpointStore::new() -> CheckpointStore {
  { entries: [], }
}

///|
pub fn CheckpointStore::save(
  self : CheckpointStore,
  checkpoint : SessionCheckpoint,
) -> Unit {
  self.entries.push(checkpoint)
}

///|
pub fn CheckpointStore::get(
  self : CheckpointStore,
  id : String,
) -> SessionCheckpoint? {
  for entry in self.entries {
    if entry.id == id {
      return Some(entry)
    }
  }
  None
}

///|
pub fn CheckpointStore::list(
  self : CheckpointStore,
  session_id : String,
) -> Array[SessionCheckpoint] {
  let out : Array[SessionCheckpoint] = []
  for entry in self.entries {
    if entry.session_id == session_id {
      out.push(entry)
    }
  }
  out
}

///|
/// Rolls back the checkpoint history for `session_id` to `id` (inclusive) and returns it.
pub fn CheckpointStore::rollback_to(
  self : CheckpointStore,
  session_id : String,
  id : String,
) -> SessionCheckpoint? {
  let mut found : SessionCheckpoint? = None
  let mut cutoff = -1
  for i = 0; i < self.entries.length(); i = i + 1 {
    let entry = self.entries[i]
    if entry.session_id == session_id && entry.id == id {
      found = Some(entry)
      cutoff = entry.turn_index
    }
  }
  guard found is Some(target) else { return None }
  let kept : Array[SessionCheckpoint] = []
  for entry in self.entries {
    if entry.session_id != session_id || entry.turn_index <= cutoff {
      kept.push(entry)
    }
  }
  self.entries.clear()
  for entry in kept {
    self.entries.push(entry)
  }
  Some(target)
}

///|
pub fn CheckpointStore::len(self : CheckpointStore) -> Int32 {
  self.entries.length()
}
