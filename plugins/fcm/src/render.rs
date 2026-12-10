//! One push object to one request: the object read by the Prodrome's own reader, the device's
//! address split and checked once, and the FCM v1 message printed from them.

use prodrome_data::literal::{Table, Value, parse_literal};

/// The grant the host signs in with, declared for sending: a service account's JWT bearer.
pub const GRANT: &str = "PLUGIN_FCM_GOOGLE";

/// The one constructor of `wit/schemas/push.schema` and its fields, in the schema's order.
const PUSH: Table = Table(&[(
    "Pushed",
    &["to", "at", "actor", "title", "body", "click", "tag"],
)]);

/// The request a push renders as: a POST of `body` to `url`.
#[derive(Debug, PartialEq, Eq)]
pub struct Post {
    pub url: String,
    pub headers: [(&'static str, String); 1],
    pub body: Vec<u8>,
}

/// Render the object `object` the core printed.
///
/// # Errors
/// The bytes are not a push, a field is missing, or `to` is not `<project>/<token>`. The words
/// never quote the object, because its `to` is a device's address.
pub fn render(object: &[u8]) -> Result<Post, String> {
    let text = std::str::from_utf8(object).map_err(|_| "the object is not text")?;
    let read = parse_literal(text, &PUSH).map_err(|_| "the object is not a push")?;
    let call = read.as_call().ok_or("the object is not a push")?;
    let field = |name: &str| {
        call.field(name)
            .and_then(Value::as_str)
            .ok_or_else(|| format!("the push has no text field {name}"))
    };
    let (project, token) = device(field("to")?).ok_or("`to` is not <project>/<token>")?;
    // A data message with no `notification` block: Google's service draws nothing this app did
    // not compose.
    let message = serde_json::json!({
        "message": {
            "token": token,
            "data": {
                "title": field("title")?,
                "body": field("body")?,
                "click": field("click")?,
                "tag": field("tag")?,
            },
            "android": {"priority": "HIGH"},
        }
    });
    Ok(Post {
        url: format!("https://fcm.googleapis.com/v1/projects/{project}/messages:send"),
        headers: [("Content-Type", "application/json".to_owned())],
        body: serde_json::to_vec(&message).map_err(|_| "the message did not print")?,
    })
}

/// The project and the registration token of a device's address, `<project>/<token>`. A project
/// id is 6 to 30 lower-case letters, digits and `-`, starting with a letter and not ending in
/// `-`; a token is one word with no `/`.
fn device(to: &str) -> Option<(&str, &str)> {
    let (project, token) = to.split_once('/')?;
    let id = project.as_bytes();
    let lawful = (6..=30).contains(&id.len())
        && id[0].is_ascii_lowercase()
        && id[id.len() - 1] != b'-'
        && id
            .iter()
            .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || *b == b'-');
    let word = !token.is_empty() && !token.contains(|c: char| c == '/' || c.is_whitespace());
    (lawful && word).then_some((project, token))
}
