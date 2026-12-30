// Server-Sent Events streaming for the ASGI ACP transport, backed by `@moonhttp/sse`.

///|
/// One SSE frame encoded via `@moonhttp/sse.Encoder`.
fn sse_frame(text : String) -> Bytes {
  @sse.Encoder::new().data(text)
}

///|
/// Holds a stream open: whatever the router hands this queue goes out as an SSE frame, a keepalive
/// goes out when nothing does, and the stream ends when the client disconnects.
async fn stream_out(
  send : @spec.Send,
  receive : @spec.Receive,
  queue : @aqueue.Queue[String],
  headers : Array[(String, String)],
  keepalive_ms : Int32,
) -> Unit {
  send(HttpResponseStart(status=200, headers~, trailers=false))
  send(HttpResponseBody(body=b"", more_body=true)) catch {
    _ => ()
  }
  let keepalive = @sse.Encoder::new().comment("keepalive")
  @async.with_task_group(async fn(group) {
    group.spawn_bg(
      async fn() {
        while true {
          match receive() {
            HttpDisconnect => break
            _ => ()
          }
        }
        queue.close()
      },
      no_wait=true,
    )
    while true {
      let message = @async.with_timeout_opt(keepalive_ms, () => queue.get()) catch {
        _ => break
      }
      match message {
        Some(text) =>
          send(HttpResponseBody(body=sse_frame(text), more_body=true)) catch {
            _ => break
          }
        None =>
          send(HttpResponseBody(body=keepalive, more_body=true)) catch {
            _ => break
          }
      }
    }
  })
  send(HttpResponseBody(body=b"", more_body=false)) catch {
    _ => ()
  }
}

///|
async fn handle_get(
  agent : &@moonacp.Agent,
  registry : Registry,
  http : @moonasgi.HttpScope,
  receive : @spec.Receive,
  send : @spec.Send,
  limits : Limits,
) -> Unit {
  if !has_token(http.headers, "accept", "text/event-stream") {
    respond(send, 406, [], "") catch {
      _ => ()
    }
    return
  }
  let connection = match header(http.headers, "acp-connection-id") {
    Some(id) =>
      match registry.connections.get(id) {
        Some(connection) => connection
        None => {
          respond(send, 404, [], "") catch {
            _ => ()
          }
          return
        }
      }
    None => {
      respond(send, 400, [], "") catch {
        _ => ()
      }
      return
    }
  }
  let queue = match header(http.headers, "acp-session-id") {
    Some(session) => connection.wire.routes.scope(session)
    None => connection.wire.routes.common
  }
  let headers : Array[(String, String)] = [
    ("content-type", "text/event-stream"),
    ("cache-control", "no-store"),
    ("x-accel-buffering", "no"),
  ]
  @async.with_task_group(async fn(group) {
    if header(http.headers, "acp-session-id") is None {
      group.spawn_bg(async fn() { connection.pump(agent) }, no_wait=true)
    }
    stream_out(send, receive, queue, headers, limits.keepalive_ms)
  })
}
