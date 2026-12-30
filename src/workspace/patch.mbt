// Context-checked Unified Diff patch application and hunk ordering validation.

///|
/// Errors raised while applying or validating a patch or edit transaction.
#derive(Eq)
pub(all) suberror PatchError {
  Overlap(hunk~ : Int32)
  Mismatch(line~ : Int32, expected~ : String, actual~ : String)
  OutOfRange(line~ : Int32)
  Conflict(path~ : String, reason~ : String)
  Escape(path~ : String)
  Io(path~ : String, reason~ : String)
}

///|
/// Checks that hunk old ranges are strictly monotonic and non-overlapping.
pub fn hunks_non_overlapping(hunks : Array[DiffHunk]) -> Bool {
  let mut cursor = 0
  for hunk in hunks {
    if hunk.old_start < cursor || hunk.old_len < 0 || hunk.new_len < 0 {
      return false
    }
    cursor = hunk.old_start + hunk.old_len
  }
  true
}

///|
/// Applies `hunks` to `source` with strict context-line matching.
pub fn apply_patch(
  source : String,
  hunks : Array[DiffHunk],
) -> String raise PatchError {
  if !hunks_non_overlapping(hunks) {
    raise PatchError::Overlap(hunk=0)
  }
  let src = split_lines(source)
  let out : Array[String] = []
  let mut pos = 0
  for hunk in hunks {
    let target = if hunk.old_start > 0 { hunk.old_start - 1 } else { 0 }
    if target > src.length() {
      raise PatchError::OutOfRange(line=hunk.old_start)
    }
    while pos < target {
      out.push(src[pos])
      pos = pos + 1
    }
    for line in hunk.lines {
      match line {
        Context(expected) => {
          if pos >= src.length() {
            raise PatchError::OutOfRange(line=pos + 1)
          }
          if src[pos] != expected {
            raise PatchError::Mismatch(line=pos + 1, expected~, actual=src[pos])
          }
          out.push(src[pos])
          pos = pos + 1
        }
        Remove(expected) => {
          if pos >= src.length() {
            raise PatchError::OutOfRange(line=pos + 1)
          }
          if src[pos] != expected {
            raise PatchError::Mismatch(line=pos + 1, expected~, actual=src[pos])
          }
          pos = pos + 1
        }
        Add(text) => out.push(text)
      }
    }
  }
  while pos < src.length() {
    out.push(src[pos])
    pos = pos + 1
  }
  out.join("\n")
}
