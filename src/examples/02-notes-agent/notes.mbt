// Session note state and helper formatters for the notes example agent.

///|
/// One session's state, kept past the connection that made it.
struct Note {
  mut cwd : String
  title : String
  mut mode : String
  mut model : String
  turns : Array[Turn]
  servers : Array[McpClient]
}

///|
/// One exchanged turn, kept for `session/load` to replay.
struct Turn {
  asked : String
  answered : String
}

///|
let modes : Array[String] = ["ask", "edit"]

///|
fn mode_list() -> Array[@moonacp.SessionMode] {
  [
    {
      id: "ask",
      name: "Ask",
      description: Some("Answer questions, change nothing"),
      meta: None,
    },
    {
      id: "edit",
      name: "Edit",
      description: Some("Make the change as well"),
      meta: None,
    },
  ]
}

///|
fn text_block(text : String) -> @moonacp.ContentBlock {
  @moonacp.ContentBlock::Text({ text, annotations: None, meta: None, })
}

///|
/// What the agent says about a prompt: the text it was given, plus a line for every media block.
fn answer_to(prompt : Array[@moonacp.ContentBlock], mode : String) -> String {
  let said : Array[String] = []
  let media : Array[String] = []
  for block in prompt {
    match block {
      @moonacp.Text(content) => said.push(content.text)
      @moonacp.Image(content) => media.push("an image (\{content.mime_type})")
      @moonacp.Audio(content) => media.push("audio (\{content.mime_type})")
      @moonacp.ResourceLink(content) =>
        media.push("the resource \{content.name}")
      @moonacp.Resource(content) =>
        media.push(
          match content.resource {
            @moonacp.Text(resource) => "the text of \{resource.uri}"
            @moonacp.Blob(resource) => "the bytes of \{resource.uri}"
          },
        )
    }
  }
  let mut out = "You said: \{said.join(" ")}"
  if !media.is_empty() {
    out = out + "\nI also received " + media.join(", ") + "."
  }
  if mode == "edit" {
    out = out + "\nI would edit the workspace now."
  } else {
    out = out + "\nI will not touch the workspace."
  }
  out
}
