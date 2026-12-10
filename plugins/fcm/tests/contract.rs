//! The contract as `wit/` vendors it: what a push object is for the host to print it, and what
//! the sink renders it as.

use fcm::render::render;
use prodrome_data::event::{canonical, parse_event};
use prodrome_declared::{Declaration, Declared};

/// The push schema.
const PUSH: &str = include_str!("../../../wit/schemas/push.schema");

/// A push to Ada's phone, in the canonical print the core's `Printed::object` gives. Its `to` is
/// the project and the registration token.
const OBJECT: &str = "Pushed(to='ada-push/token-ada', at=datetime(2026, 12, 1, 7, 30, 0), actor='suzatary', title='Suzatary', body='2 new todos', click='https://box.example.test/#/', tag='bell')";

/// The object is one of the push schema, prints back to its own bytes, and the sink renders it as
/// a data message to its project, with no `notification` block.
#[test]
fn the_object_is_one_the_sink_reads() {
    let schema = Declaration::admit(PUSH).unwrap_or_else(|refused| panic!("{refused}"));
    let event: Declared =
        parse_event(&schema, OBJECT).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(canonical(&event), OBJECT);
    let post = render(OBJECT.as_bytes()).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(
        post.url,
        "https://fcm.googleapis.com/v1/projects/ada-push/messages:send"
    );
    let body: serde_json::Value = serde_json::from_slice(&post.body).expect("json");
    assert_eq!(
        body,
        serde_json::json!({"message": {
            "token": "token-ada",
            "data": {
                "title": "Suzatary",
                "body": "2 new todos",
                "click": "https://box.example.test/#/",
                "tag": "bell",
            },
            "android": {"priority": "HIGH"},
        }})
    );
}
