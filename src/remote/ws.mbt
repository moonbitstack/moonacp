// Full-duplex single-connection WebSocket client transport for ACP (`open_ws`).

///|
/// Configuration for remote transports, resolved via `@moonknob`.
#derive(Eq)
pub(all) struct RemoteConfig {
  timeout_ms : Int32
  queue_cap : Int32
}

///|
pub extend RemoteConfig with Eq::{equal, not_equal}

///|
pub let default_config : RemoteConfig = { timeout_ms: 60000, queue_cap: 64, }

///|
/// Resolves `RemoteConfig` following `@moonknob` precedence (`Preset < Config < Flat`).
#callsite(autofill(loc))
pub fn RemoteConfig::resolve(
  config? : RemoteConfig,
  timeout_ms? : Int32,
  queue_cap? : Int32,
  wins~ : @moonknob.Wins = @moonknob.Wins::Extra,
  clash~ : @moonknob.OnClash[RemoteConfig] = @moonknob.OnClash::Ignore,
  loc~ : SourceLoc,
) -> RemoteConfig {
  let base = config.unwrap_or(default_config)
  let merge = @moonknob.Merge::new(wins)
  let merged : RemoteConfig = {
    timeout_ms: merge.pick("timeout_ms", base.timeout_ms, timeout_ms),
    queue_cap: merge.pick("queue_cap", base.queue_cap, queue_cap),
  }
  merge.settle(clash, base, merged, "remote.RemoteConfig::resolve", loc~)
}

///|
/// A full-duplex single-WebSocket connection to a remote ACP agent.
pub struct WsRemote {
  socket : @ws.WebSocket
  inbound : @aqueue.Queue[String]
  mut closed : Bool
  reader : Ref[@async.Task[Unit]?]
  conn : Ref[@moonacp.Conn?]
}

///|
/// Connects to an ACP agent over WebSocket (`ws://` or `wss://`).
pub async fn open_ws(
  client : &@moonacp.Client,
  ws_url : String,
  headers? : Array[(String, String)],
  config? : RemoteConfig,
) -> WsRemote raise @moonacp.Refused {
  let cfg = config.unwrap_or(default_config)
  let http = @moonfetch.Client::new() catch {
    _ =>
      raise @moonacp.Refused::Closed(reason="the HTTP client cannot be built")
  }
  let socket = @ws.connect(
    http,
    ws_url,
    headers=headers.unwrap_or([]),
    timeout=cfg.timeout_ms,
  ) catch {
    err =>
      raise @moonacp.Refused::Closed(reason="websocket connect failed: \{err}")
  }
  let remote = WsRemote::{
    socket,
    inbound: @aqueue.Queue::Queue(kind=@aqueue.Kind::Blocking(cfg.queue_cap)),
    closed: false,
    reader: Ref(None),
    conn: Ref(None),
  }
  let conn = @moonacp.connect(client, remote)
  remote.conn.val = Some(conn)
  remote
}

///|
pub fn WsRemote::conn(self : WsRemote) -> @moonacp.Conn {
  match self.conn.val {
    Some(conn) => conn
    None => abort("the websocket transport was never wired to a connection")
  }
}

///|
/// Runs the WebSocket reader loop and JSON-RPC peer loop together.
/// Cancellation cancels the background read task first and closes the socket on exit.
pub async fn WsRemote::run(self : WsRemote) -> Unit {
  @async.with_task_group(async fn(group) {
    let task = group.spawn(async fn() {
      defer {
        self.inbound.close()
        @async.protect_from_cancel(async fn() {
          self.socket.close() catch {
            _ => ()
          }
        })
        self.closed = true
      }
      while !self.closed {
        let msg = self.socket.recv() catch { _ => break }
        match msg {
          Some(@ws.Message::Text(text)) =>
            self.inbound.put(text) catch {
              _ => break
            }
          Some(@ws.Message::Binary(_)) => ()
          Some(@ws.Message::Close(..)) | None => break
        }
      }
    })
    self.reader.val = Some(task)
    self.conn().run()
    self.close()
  })
}

///|
/// Closes the connection safely: cancels the background reader first so it closes the socket.
pub async fn WsRemote::close(self : WsRemote) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  match self.reader.val {
    Some(task) => task.cancel()
    None => {
      self.inbound.close()
      self.socket.close() catch {
        _ => ()
      }
    }
  }
}

///|
pub impl @moonsync.AsyncClosable for WsRemote with fn close_async(self) {
  self.close()
}

///|
impl @peer.Frames for WsRemote with fn read(self) {
  let text = self.inbound.get() catch { _ => return None }
  Some(text)
}

///|
impl @peer.Frames for WsRemote with fn write(self, text) {
  if self.closed {
    return
  }
  self.socket.send_text(text) catch {
    _ => self.close()
  }
}
