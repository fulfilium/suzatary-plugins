//! The contract as `wit/` vendors it: what an item must be for the host to admit it.

use ics::item::SCHEMA;
use prodrome_data::event::{canonical, parse_event};
use prodrome_data::schema::Schema as _;
use prodrome_declared::{Declaration, Declared};

/// The calendar's reading schema.
const CALENDAR: &str = include_str!("../../../wit/schemas/calendar.schema");

/// The registers a calendar reads: a store is a calendar when its schema has every one.
const REGISTERS: [&str; 7] = [
    "attendees",
    "name",
    "place",
    "status",
    "title",
    "unnamed",
    "when",
];

/// Each event as the contract reads it: an event of the calendar's schema, under the name
/// [`SCHEMA`], that prints back to its own bytes and says the plugin `ics` wrote it.
pub fn admitted(events: &[Vec<u8>]) -> Result<(), String> {
    let schema = Declaration::admit(CALENDAR).map_err(|refused| refused.to_string())?;
    if schema.name().as_str() != SCHEMA {
        return Err(format!(
            "the schema is {}, not {SCHEMA}",
            schema.name().as_str()
        ));
    }
    if let Some(missing) = REGISTERS
        .iter()
        .find(|name| schema.register(name).is_none())
    {
        return Err(format!("the schema has no register {missing}"));
    }
    events.iter().try_for_each(|bytes| {
        let text = std::str::from_utf8(bytes).map_err(|refused| refused.to_string())?;
        let event: Declared =
            parse_event(&schema, text).map_err(|refused| format!("{refused}: {text}"))?;
        if canonical(&event) != text {
            return Err(format!("does not print back: {text}"));
        }
        if event.actor().as_str() != "ics" {
            return Err(format!("not the plugin's own: {text}"));
        }
        Ok(())
    })
}

/// The check refuses an item of another actor, a field its type refuses, and a second spelling.
#[test]
fn an_item_the_host_would_refuse_is_refused() {
    use ics::item::{Item, Status, Table, When};
    let item = Item {
        calendar: "PLUGIN_ICS_HOME".to_owned(),
        uid: "one@example.test".to_owned(),
        occurrence: "20261006T150000Z".to_owned(),
        title: "Call".to_owned(),
        when: When::Timed {
            start: "2026-10-06T15:00:00Z".to_owned(),
            end: "2026-10-06T15:30:00Z".to_owned(),
        },
        place: String::new(),
        attendees: vec!["Ada".to_owned()],
        unnamed: 0,
        status: Status::Confirmed,
        name: String::new(),
    };
    let at = ics::item::at(chrono::DateTime::UNIX_EPOCH.naive_utc()).expect("an instant");
    let event = String::from_utf8(item.event(at, &Table::new("ics"))).expect("an event is text");
    assert_eq!(admitted(&[event.clone().into_bytes()]), Ok(()));
    for (from, to) in [
        ("actor='ics'", "actor='other'"),
        ("status='confirmed'", "status='maybe'"),
        ("title='Call'", "title=\"Call\""),
    ] {
        let wrong = event.replace(from, to);
        assert_ne!(wrong, event);
        assert!(admitted(&[wrong.into_bytes()]).is_err(), "{to} admitted");
    }
}
