//! The contract as `wit/` vendors it: what a push object is for the host to print it, and what
//! the sink renders it as.

use ntfy::render::render;
use prodrome_data::event::{canonical, parse_event};
use prodrome_declared::{Declaration, Declared};

/// The push schema.
const PUSH: &str = include_str!("../../../wit/schemas/push.schema");

/// A push to Ada's topic, in the canonical print the core's `Printed::object` gives.
const OBJECT: &str = "Pushed(to='topic-ada', at=datetime(2026, 12, 1, 7, 30, 0), actor='suzatary', title='Suzatary', body='2 new todos', click='https://box.example.test/#/', tag='bell')";

/// The object is one of the push schema, prints back to its own bytes, and the sink's reader
/// reads each field it renders from.
#[test]
fn the_object_is_one_the_sink_reads() {
    let schema = Declaration::admit(PUSH).unwrap_or_else(|refused| panic!("{refused}"));
    let event: Declared =
        parse_event(&schema, OBJECT).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(canonical(&event), OBJECT);
    let post = render(OBJECT.as_bytes()).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(post.url, "https://ntfy.sh/topic-ada");
    assert_eq!(post.body, b"2 new todos");
}
