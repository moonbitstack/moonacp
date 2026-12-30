// Sans-I/O Unified Diff model, generator, renderer, and parser.

///|
/// One line inside a unified diff hunk.
#derive(Eq)
pub(all) enum DiffLine {
  Context(String)
  Add(String)
  Remove(String)
}

///|
pub extend DiffLine with Eq::{equal, not_equal}

///|
/// One contiguous hunk in a unified diff.
#derive(Eq)
pub(all) struct DiffHunk {
  old_start : Int32
  old_len : Int32
  new_start : Int32
  new_len : Int32
  lines : Array[DiffLine]
}

///|
pub extend DiffHunk with Eq::{equal, not_equal}

///|
/// A unified diff for a single file.
#derive(Eq)
pub(all) struct UnifiedDiff {
  path : String
  old_text : String?
  new_text : String
  hunks : Array[DiffHunk]
}

///|
pub extend UnifiedDiff with Eq::{equal, not_equal}

///|
fn split_lines(text : String) -> Array[String] {
  if text == "" {
    return []
  }
  let out : Array[String] = []
  for part in text.split("\n") {
    let s = part.to_owned()
    if s.has_suffix("\r") {
      out.push(s[0:s.length() - 1].to_owned())
    } else {
      out.push(s)
    }
  }
  out
}

///|
/// Computes a unified diff between `old_text` and `new_text` for `path`.
pub fn unified_diff(
  path : String,
  old_text : String,
  new_text : String,
) -> UnifiedDiff {
  let old_lines = split_lines(old_text)
  let new_lines = split_lines(new_text)
  let mut prefix = 0
  let max_prefix = if old_lines.length() < new_lines.length() {
    old_lines.length()
  } else {
    new_lines.length()
  }
  while prefix < max_prefix && old_lines[prefix] == new_lines[prefix] {
    prefix = prefix + 1
  }
  let mut old_end = old_lines.length()
  let mut new_end = new_lines.length()
  while old_end > prefix &&
        new_end > prefix &&
        old_lines[old_end - 1] == new_lines[new_end - 1] {
    old_end = old_end - 1
    new_end = new_end - 1
  }
  let hunks : Array[DiffHunk] = []
  if prefix < old_end || prefix < new_end {
    let ctx_start = if prefix > 3 { prefix - 3 } else { 0 }
    let ctx_end_old = if old_end + 3 < old_lines.length() {
      old_end + 3
    } else {
      old_lines.length()
    }
    let ctx_end_new = if new_end + 3 < new_lines.length() {
      new_end + 3
    } else {
      new_lines.length()
    }
    let lines : Array[DiffLine] = []
    for i = ctx_start; i < prefix; i = i + 1 {
      lines.push(Context(old_lines[i]))
    }
    for i = prefix; i < old_end; i = i + 1 {
      lines.push(Remove(old_lines[i]))
    }
    for i = prefix; i < new_end; i = i + 1 {
      lines.push(Add(new_lines[i]))
    }
    for i = old_end; i < ctx_end_old; i = i + 1 {
      lines.push(Context(old_lines[i]))
    }
    hunks.push({
      old_start: ctx_start + 1,
      old_len: ctx_end_old - ctx_start,
      new_start: ctx_start + 1,
      new_len: ctx_end_new - ctx_start,
      lines,
    })
  }
  {
    path,
    old_text: if old_text == "" {
      None
    } else {
      Some(old_text)
    },
    new_text,
    hunks,
  }
}

///|
/// Renders a `UnifiedDiff` as standard GNU unified diff text.
pub fn UnifiedDiff::render(self : UnifiedDiff) -> String {
  let buf = StringBuilder()
  buf.write_string("--- a/\{self.path}\n")
  buf.write_string("+++ b/\{self.path}\n")
  for hunk in self.hunks {
    buf.write_string(
      "@@ -\{hunk.old_start},\{hunk.old_len} +\{hunk.new_start},\{hunk.new_len} @@\n",
    )
    for line in hunk.lines {
      match line {
        Context(s) => buf.write_string(" \{s}\n")
        Remove(s) => buf.write_string("-\{s}\n")
        Add(s) => buf.write_string("+\{s}\n")
      }
    }
  }
  buf.to_string()
}

///|
/// Converts this diff into an ACP `ToolCallContent::Diff` preview payload.
pub fn UnifiedDiff::to_acp_diff(self : UnifiedDiff) -> @moonacp.ToolCallContent {
  @moonacp.ToolCallContent::Diff({
    path: self.path,
    new_text: self.new_text,
    old_text: self.old_text,
    meta: None,
  })
}
