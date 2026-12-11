//! One event object to one request: the object read by [`ics::insert::read`], and Graph's event
//! printed from it.

use chrono::NaiveTime;
use ics::insert::{Post, Span, read};
use serde_json::json;

/// The grant the host signs in with: the one the account's own table, `microsoft`, declares.
pub const GRANT: &str = "PLUGIN_MICROSOFT_CALENDAR";

const EVENTS: &str = "https://graph.microsoft.com/v1.0/me/calendar/events";

/// How Graph spells a wall time. The zone is always UTC, so a time zone is never read.
const WALL: &str = "%Y-%m-%dT%H:%M:%S";

/// Render the object `object` the core printed.
///
/// # Errors
/// The bytes are not an inserted event (see [`ics::insert::read`]).
pub fn render(object: &[u8]) -> Result<Post, String> {
    let insert = read(object)?;
    // An all-day span is its two days at midnight.
    let (start, end, all_day) = match insert.when {
        Span::Timed { start, end } => (start, end, false),
        Span::AllDay { start, end } => (
            start.and_time(NaiveTime::MIN),
            end.and_time(NaiveTime::MIN),
            true,
        ),
    };
    let wall = |at: chrono::NaiveDateTime| json!({"dateTime": at.format(WALL).to_string(), "timeZone": "UTC"});
    let mut body = json!({
        "transactionId": insert.event,
        "subject": insert.title,
        "isAllDay": all_day,
        "start": wall(start),
        "end": wall(end),
    });
    if !insert.place.is_empty() {
        body["location"] = json!({"displayName": insert.place});
    }
    if !insert.attendees.is_empty() {
        body["attendees"] = insert
            .attendees
            .iter()
            .map(|a| json!({"emailAddress": {"address": a}, "type": "required"}))
            .collect();
    }
    Ok(Post {
        url: EVENTS.to_owned(),
        body: serde_json::to_vec(&body).map_err(|_| "the event did not print")?,
    })
}
