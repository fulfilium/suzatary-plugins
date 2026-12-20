//! The contract as `wit/` vendors it: what an item must be for the host to admit it. The events
//! come from one answer of each shape Graph gives, read as the component reads it.

use graphcalendar::read::occurrences;
use ics::item::{self, SCHEMA, Table};
use ics::rest::{Calendars, Listed};
use prodrome_data::event::{canonical, parse_event};
use prodrome_data::schema::Schema as _;
use prodrome_declared::{Declaration, Declared};

/// The calendar's reading schema, which `graphcalendar.schema` links to.
const CALENDAR: &str = include_str!("../graphcalendar.schema");

/// A timed event of a series, an all-day one, a cancelled one and one an insert made, as Graph
/// answers them.
const EVENTS: &str = r#"{"value":[
  {"id":"a1","iCalUId":"choir@example.test","subject":"Choir practice","isAllDay":false,"isCancelled":false,
   "showAs":"busy","location":{"displayName":"Village hall"},"originalStart":"2026-12-02T18:00:00Z",
   "start":{"dateTime":"2026-12-02T18:00:00.0000000","timeZone":"UTC"},
   "end":{"dateTime":"2026-12-02T20:00:00.0000000","timeZone":"UTC"},
   "attendees":[{"emailAddress":{"name":"Bo","address":"bo@example.test"}}]},
  {"id":"a2","iCalUId":"birthday@example.test","subject":"Ada's birthday","isAllDay":true,
   "start":{"dateTime":"2026-12-12T00:00:00.0000000","timeZone":"UTC"},
   "end":{"dateTime":"2026-12-13T00:00:00.0000000","timeZone":"UTC"}},
  {"id":"a3","iCalUId":"dentist@example.test","subject":"Dentist","isCancelled":true,"showAs":"tentative",
   "start":{"dateTime":"2026-12-03T10:00:00.0000000","timeZone":"UTC"},
   "end":{"dateTime":"2026-12-03T10:30:00.0000000","timeZone":"UTC"}},
  {"id":"a4","iCalUId":"sync@example.test","transactionId":"ev-ada-1","subject":"Standup",
   "start":{"dateTime":"2026-12-04T13:00:00.0000000","timeZone":"UTC"},
   "end":{"dateTime":"2026-12-04T13:30:00.0000000","timeZone":"UTC"}}]}"#;

/// Each event as the contract reads it: an event of the calendar's schema, under the name
/// [`SCHEMA`], that prints back to its own bytes and says the plugin `microsoft` wrote it.
fn admitted(events: &[Vec<u8>]) -> Result<(), String> {
    let schema = Declaration::admit(CALENDAR).map_err(|refused| refused.to_string())?;
    if schema.name().as_str() != SCHEMA {
        return Err(format!(
            "the schema is {}, not {SCHEMA}",
            schema.name().as_str()
        ));
    }
    events.iter().try_for_each(|bytes| {
        let text = std::str::from_utf8(bytes).map_err(|refused| refused.to_string())?;
        let event: Declared =
            parse_event(&schema, text).map_err(|refused| format!("{refused}: {text}"))?;
        if canonical(&event) != text {
            return Err(format!("does not print back: {text}"));
        }
        if event.actor().as_str() != "microsoft" {
            return Err(format!("not the plugin's own: {text}"));
        }
        Ok(())
    })
}

#[test]
fn every_item_is_admitted_as_the_plugins_own() {
    let table = Table::new("microsoft");
    let mut get = |_: &str| Ok((200, EVENTS.as_bytes().to_vec()));
    let day = chrono::NaiveDate::from_ymd_opt(2026, 11, 30).expect("a day");
    let window = (
        day.and_time(chrono::NaiveTime::MIN),
        day.and_time(chrono::NaiveTime::MIN),
    );
    let calendars: Calendars = [(
        "PLUGIN_MICROSOFT_calendar".to_owned(),
        Listed::new("AAMkAdaExample=".to_owned(), Some("Ada")),
    )]
    .into_iter()
    .collect();
    let items = occurrences(
        &mut get,
        &calendars,
        "PLUGIN_MICROSOFT_calendar",
        window,
        &mut |line| panic!("left out: {line}"),
    )
    .expect("the events");
    assert_eq!(items.len(), 4);
    // An event an insert made is read under the insert's key, any other under its iCalUId.
    let uids: Vec<&str> = items.iter().map(|item| item.uid.as_str()).collect();
    assert_eq!(
        uids,
        [
            "birthday@example.test",
            "choir@example.test",
            "dentist@example.test",
            "ev-ada-1"
        ]
    );
    let at = item::at(window.0).expect("an instant the store holds");
    let events: Vec<Vec<u8>> = items.iter().map(|item| item.event(at, &table)).collect();
    admitted(&events).unwrap_or_else(|refused| panic!("{refused}"));
}
