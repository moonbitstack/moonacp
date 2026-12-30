// Bounded terminal output ring buffer enforcing `output_byte_limit`.

///|
/// Ring buffer storing up to `limit` trailing bytes of terminal output.
pub struct TerminalBuffer {
  limit : Int32
  mut data : Bytes
  mut truncated : Bool
  mut exit_code : Int64?
  mut signal : String?
}

///|
pub fn TerminalBuffer::new(limit~ : Int32 = 262144) -> TerminalBuffer {
  let bound = if limit > 0 { limit } else { 1 }
  { limit: bound, data: b"", truncated: false, exit_code: None, signal: None, }
}

///|
/// Appends raw bytes, dropping oldest bytes when exceeding `limit`.
pub fn TerminalBuffer::push(self : TerminalBuffer, chunk : BytesView) -> Unit {
  let combined = self.data + chunk.to_owned()
  if combined.length() > self.limit {
    let start = combined.length() - self.limit
    self.data = combined.exact_view(start~).to_owned()
    self.truncated = true
  } else {
    self.data = combined
  }
}

///|
/// Appends UTF-8 text to the buffer.
pub fn TerminalBuffer::push_text(self : TerminalBuffer, text : String) -> Unit {
  self.push(@utf8.encode(text))
}

///|
/// Marks the command as exited.
pub fn TerminalBuffer::finish(
  self : TerminalBuffer,
  exit_code? : Int64,
  signal? : String,
) -> Unit {
  self.exit_code = exit_code
  self.signal = signal
}

///|
/// Returns the current ACP `TerminalOutput` snapshot.
pub fn TerminalBuffer::snapshot(
  self : TerminalBuffer,
) -> @moonacp.TerminalOutput {
  let exit_status = match (self.exit_code, self.signal) {
    (None, None) => None
    (code, sig) =>
      Some(@moonacp.ExitStatus::{ exit_code: code, signal: sig, meta: None, })
  }
  {
    output: @utf8.decode_lossy(self.data),
    truncated: self.truncated,
    exit_status,
    meta: None,
  }
}

///|
pub fn TerminalBuffer::byte_len(self : TerminalBuffer) -> Int32 {
  self.data.length()
}

///|
pub fn TerminalBuffer::is_truncated(self : TerminalBuffer) -> Bool {
  self.truncated
}
