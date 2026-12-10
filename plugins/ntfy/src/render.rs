//! One push object to one request: the object read by the Prodrome's own reader, the topic
//! checked once, and the relay's request printed from them.

use prodrome_data::literal::{Table, Value, parse_literal};

/// The relay's origin, which the manifest declares as the prefix of every request.
const RELAY: &str = "https://ntfy.sh/";

/// The one constructor of `wit/schemas/push.schema` and its fields, in the schema's order.
const PUSH: Table = Table(&[(
    "Pushed",
    &["to", "at", "actor", "title", "body", "click", "tag"],
)]);

/// The request a push renders as: a POST of `body` to `url`.
#[derive(Debug, PartialEq, Eq)]
pub struct Post {
    pub url: String,
    pub headers: [(&'static str, String); 3],
    pub body: Vec<u8>,
}

/// Render the object `object` the core printed.
///
/// # Errors
/// The bytes are not a push, a field is missing, or `to` is not a ntfy topic. The words never
/// quote the object, because its `to` is a secret.
pub fn render(object: &[u8]) -> Result<Post, String> {
    let text = std::str::from_utf8(object).map_err(|_| "the object is not text")?;
    let read = parse_literal(text, &PUSH).map_err(|_| "the object is not a push")?;
    let call = read.as_call().ok_or("the object is not a push")?;
    let field = |name: &str| {
        call.field(name)
            .and_then(Value::as_str)
            .ok_or_else(|| format!("the push has no text field {name}"))
    };
    let to = field("to")?;
    // The topic is one path segment: ntfy's topics are letters, digits, `_` and `-`, 64 at most.
    // Anything else could end the segment and reach another path of the relay.
    if !(1..=64).contains(&to.len())
        || !to
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b"_-".contains(&b))
    {
        return Err("`to` is not a ntfy topic".to_owned());
    }
    Ok(Post {
        url: format!("{RELAY}{to}"),
        headers: [
            ("Title", field("title")?.to_owned()),
            ("Click", field("click")?.to_owned()),
            ("Tags", field("tag")?.to_owned()),
        ],
        body: field("body")?.as_bytes().to_vec(),
    })
}
