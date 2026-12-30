// WebSocket full-duplex upgrade handler for the ASGI ACP transport.

///|
/// A WebSocket carries the same messages as the streams, so one queue serves the whole connection.
async fn handle_websocket(
  agent : &@moonacp.Agent,
  registry : Registry,
  receive : @spec.Receive,
  send : @spec.Send,
  limits : Limits,
) -> Unit {
  match receive() {
    WebSocketConnect => ()
    _ => return
  }
  let connection = Connection::new(registry.name(), limits)
  connection.wire.routes.unified = true
  registry.connections[connection.id] = connection
  send(
    WebSocketAccept(subprotocol=None, headers=[
      ("acp-connection-id", connection.id),
    ]),
  ) catch {
    _ => ()
  }
  @async.with_task_group(async fn(group) {
    group.spawn_bg(async fn() { connection.pump(agent) }, no_wait=true)
    group.spawn_bg(async fn() {
      while true {
        let text = connection.wire.routes.common.get() catch { _ => break }
        send(WebSocketSendText(text)) catch {
          _ => break
        }
      }
    })
    while true {
      match receive() {
        WebSocketReceive(text=Some(text), ..) => connection.post(text)
        WebSocketReceive(bytes=Some(_), ..) => ()
        WebSocketDisconnect(code~, ..) => {
          registry.connections.remove(connection.id)
          connection.close()
          ignore(code)
          break
        }
        _ => break
      }
    }
  })
}
