//! One event object to one request: the object read by [`ics::insert::read`], and Google's insert
//! printed from it.

use ics::insert::{Post, Span, read};
use ics::item::{DAY, INSTANT};
use serde_json::json;

/// The grant the host signs in with: the one the account's own table, `gmail`, declares.
pub const GRANT: &str = "PLUGIN_GMAIL_GOOGLE";

const EVENTS: &str = "https://www.googleapis.com/calendar/v3/calendars/primary/events";

/// Render the object `object` the core printed.
///
/// # Errors
/// The bytes are not an inserted event (see [`ics::insert::read`]).
pub fn render(object: &[u8]) -> Result<Post, String> {
    let insert = read(object)?;
    let (start, end) = match insert.when {
        Span::Timed { start, end } => (
            json!({"dateTime": start.format(INSTANT).to_string()}),
            json!({"dateTime": end.format(INSTANT).to_string()}),
        ),
        Span::AllDay { start, end } => (
            json!({"date": start.format(DAY).to_string()}),
            json!({"date": end.format(DAY).to_string()}),
        ),
    };
    let mut body = json!({
        "id": insert.event,
        "summary": insert.title,
        "start": start,
        "end": end,
    });
    if !insert.place.is_empty() {
        body["location"] = json!(insert.place);
    }
    let url = if insert.attendees.is_empty() {
        EVENTS.to_owned()
    } else {
        // Guests get the invitation and a Meet link. The insert's key is the link's request id,
        // so a second insert of the object makes no second conference.
        body["attendees"] = insert
            .attendees
            .iter()
            .map(|a| json!({"email": a}))
            .collect();
        body["conferenceData"] = json!({"createRequest": {
            "requestId": insert.event,
            "conferenceSolutionKey": {"type": "hangoutsMeet"},
        }});
        format!("{EVENTS}?conferenceDataVersion=1&sendUpdates=all")
    };
    Ok(Post {
        url,
        body: serde_json::to_vec(&body).map_err(|_| "the insert did not print")?,
    })
}
