//! The contract as `wit/` vendors it: what an event object is for the host to print it, and what
//! the sink renders it as.

use googlecalendar_insert::render::render;
use prodrome_data::event::{canonical, parse_event};
use prodrome_declared::{Declaration, Declared};

/// The event schema.
const EVENT: &str = include_str!("../../../wit/schemas/event.schema");

/// A timed event with a guest, in the canonical print the core's `Printed::object` gives.
const OBJECT: &str = "Inserted(event='ev-ada-1', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Standup', when='2026-10-05T13:00:00Z/2026-10-05T13:30:00Z', place='Room 1', attendees=('ada@example.test',))";

/// The object is one of the event schema, prints back to its own bytes, and the sink renders it
/// as one insert, with the guest and the conference request.
#[test]
fn the_object_is_one_the_sink_reads() {
    let schema = Declaration::admit(EVENT).unwrap_or_else(|refused| panic!("{refused}"));
    let event: Declared =
        parse_event(&schema, OBJECT).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(canonical(&event), OBJECT);
    let post = render(OBJECT.as_bytes()).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(
        post.url,
        "https://www.googleapis.com/calendar/v3/calendars/primary/events?conferenceDataVersion=1&sendUpdates=all"
    );
    let body: serde_json::Value = serde_json::from_slice(&post.body).expect("json");
    assert_eq!(
        body,
        serde_json::json!({
            "id": "ev-ada-1",
            "summary": "Standup",
            "start": {"dateTime": "2026-10-05T13:00:00Z"},
            "end": {"dateTime": "2026-10-05T13:30:00Z"},
            "location": "Room 1",
            "attendees": [{"email": "ada@example.test"}],
            "conferenceData": {"createRequest": {
                "requestId": "ev-ada-1",
                "conferenceSolutionKey": {"type": "hangoutsMeet"},
            }},
        })
    );
}
