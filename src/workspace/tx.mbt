// Atomic multi-file VFS edit transaction with `@moonglob` jail and SHA-256 baseline checks.

///|
/// Workspace resource limits resolved via `@moonknob`.
#derive(Eq)
pub(all) struct WorkspaceLimits {
  max_files : Int32
  max_file_bytes : Int32
  output_byte_limit : Int32
}

///|
pub extend WorkspaceLimits with Eq::{equal, not_equal}

///|
pub let workspace_limits : WorkspaceLimits = {
  max_files: 256,
  max_file_bytes: 4194304,
  output_byte_limit: 262144,
}

///|
/// Resolves `WorkspaceLimits` following `@moonknob` precedence (`Preset < Config < Flat`).
#callsite(autofill(loc))
pub fn WorkspaceLimits::resolve(
  config? : WorkspaceLimits,
  max_files? : Int32,
  max_file_bytes? : Int32,
  output_byte_limit? : Int32,
  wins~ : @moonknob.Wins = @moonknob.Wins::Extra,
  clash~ : @moonknob.OnClash[WorkspaceLimits] = @moonknob.OnClash::Ignore,
  loc~ : SourceLoc,
) -> WorkspaceLimits {
  let base = config.unwrap_or(workspace_limits)
  let merge = @moonknob.Merge::new(wins)
  let merged : WorkspaceLimits = {
    max_files: merge.pick("max_files", base.max_files, max_files),
    max_file_bytes: merge.pick(
      "max_file_bytes",
      base.max_file_bytes,
      max_file_bytes,
    ),
    output_byte_limit: merge.pick(
      "output_byte_limit",
      base.output_byte_limit,
      output_byte_limit,
    ),
  }
  merge.settle(clash, base, merged, "workspace.WorkspaceLimits::resolve", loc~)
}

///|
pub struct StagedEdit {
  rel_path : String
  full_path : String
  baseline_hash : Bytes?
  baseline_bytes : Bytes?
  new_text : String
  new_bytes : Bytes
}

///|
fn vfs_reason(err : @vfs.Refused) -> String {
  match err {
    NotFound(path~) => "not found: \{path}"
    AlreadyExists(path~) => "already exists: \{path}"
    NotADir(path~) => "not a directory: \{path}"
    IsADir(path~) => "is a directory: \{path}"
    Permission(path~) => "permission denied: \{path}"
    Io(msg) => msg
  }
}

///|
/// Atomic multi-file edit transaction over `&@moonnet/vfs.Fs`.
pub struct EditTx {
  fs : &@vfs.Fs
  root : String
  limits : WorkspaceLimits
  staged : Array[StagedEdit]
}

///|
/// Begins a new transaction rooted at `root`. All staged paths are jailed inside `root`.
pub fn EditTx::new(
  fs : &@vfs.Fs,
  root : String,
  limits~ : WorkspaceLimits = workspace_limits,
) -> EditTx {
  { fs, root, limits, staged: [], }
}

///|
/// Resolves a relative path inside the transaction root, rejecting escapes.
fn EditTx::resolve_path(
  self : EditTx,
  rel_path : String,
) -> String raise PatchError {
  @moonglob.jail_resolve(self.root, rel_path) catch {
    _ => raise PatchError::Escape(path=rel_path)
  }
}

///|
/// Stages a file write, capturing its current baseline bytes and SHA-256 hash.
pub fn EditTx::stage(
  self : EditTx,
  rel_path : String,
  new_text : String,
) -> Unit raise PatchError {
  if self.staged.length() >= self.limits.max_files {
    raise PatchError::Conflict(path=rel_path, reason="too many staged files")
  }
  let new_bytes = @utf8.encode(new_text)
  if new_bytes.length() > self.limits.max_file_bytes {
    raise PatchError::Conflict(path=rel_path, reason="file exceeds byte limit")
  }
  let full_path = self.resolve_path(rel_path)
  let (baseline_bytes, baseline_hash) = if self.fs.exists(full_path) {
    let bytes = self.fs.read(full_path) catch {
      err => raise PatchError::Io(path=rel_path, reason=vfs_reason(err))
    }
    (Some(bytes), Some(@sha2.hash(bytes)))
  } else {
    (None, None)
  }
  self.staged.push({
    rel_path,
    full_path,
    baseline_hash,
    baseline_bytes,
    new_text,
    new_bytes,
  })
}

///|
/// Generates Unified Diff previews for all staged edits without mutating the VFS.
pub fn EditTx::preview(self : EditTx) -> Array[UnifiedDiff] {
  let out : Array[UnifiedDiff] = []
  for edit in self.staged {
    let old_text = match edit.baseline_bytes {
      Some(bytes) => @utf8.decode_lossy(bytes)
      None => ""
    }
    out.push(unified_diff(edit.rel_path, old_text, edit.new_text))
  }
  out
}

///|
/// Restores previously written files to their baseline state in reverse order.
fn EditTx::restore(self : EditTx, written : Array[StagedEdit]) -> Unit {
  for i = written.length() - 1; i >= 0; i = i - 1 {
    let edit = written[i]
    match edit.baseline_bytes {
      Some(bytes) => self.fs.write(edit.full_path, bytes) catch { _ => () }
      None => self.fs.remove(edit.full_path) catch { _ => () }
    }
  }
}

///|
/// Verifies every staged baseline SHA-256 hash, then writes all files atomically.
/// If any file conflicts or fails to write, all earlier writes are rolled back.
pub fn EditTx::commit(self : EditTx) -> Unit raise PatchError {
  // Phase 1: optimistic concurrency check against current VFS contents.
  for edit in self.staged {
    let exists = self.fs.exists(edit.full_path)
    match edit.baseline_hash {
      Some(expected) => {
        if !exists {
          raise PatchError::Conflict(
            path=edit.rel_path,
            reason="file was deleted before commit",
          )
        }
        let current = self.fs.read(edit.full_path) catch {
          err =>
            raise PatchError::Io(path=edit.rel_path, reason=vfs_reason(err))
        }
        if @sha2.hash(current) != expected {
          raise PatchError::Conflict(
            path=edit.rel_path,
            reason="file modified concurrently",
          )
        }
      }
      None =>
        if exists {
          raise PatchError::Conflict(
            path=edit.rel_path,
            reason="file was created concurrently",
          )
        }
    }
  }
  // Phase 2: apply writes; rollback all written entries on any error.
  let written : Array[StagedEdit] = []
  for edit in self.staged {
    self.fs.write(edit.full_path, edit.new_bytes) catch {
      err => {
        self.restore(written)
        raise PatchError::Io(path=edit.rel_path, reason=vfs_reason(err))
      }
    }
    written.push(edit)
  }
}

///|
/// Explicitly restores all staged files to their captured baseline contents.
pub fn EditTx::rollback(self : EditTx) -> Unit {
  self.restore(self.staged)
}
