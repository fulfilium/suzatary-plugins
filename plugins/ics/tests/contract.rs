//! The contract as `wit/` vendors it: what an item must be for the host to admit it.

use ics::item::SCHEMA;
use prodrome_data::event::{canonical, parse_event};
use prodrome_data::schema::Schema as _;
use prodrome_declared::{Declaration, Declared};

/// The calendar's reading schema.
const CALENDAR: &str = include_str!("../../../wit/schemas/calendar.schema");

/// The registers a calendar reads: a store is a calendar when its schema has every one.
const REGISTERS: [&str; 6] = ["attendees", "place", "status", "title", "unnamed", "when"];

/// Each event as the contract reads it: an event of the calendar's schema, under the name
/// [`SCHEMA`], that prints back to its own bytes and says the plugin `ics` wrote it.
pub fn admitted(events: &[Vec<u8>]) -> Result<Vec<Declared>, String> {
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
    events
        .iter()
        .map(|bytes| {
            let text = std::str::from_utf8(bytes).map_err(|refused| refused.to_string())?;
            let event: Declared =
                parse_event(&schema, text).map_err(|refused| format!("{refused}: {text}"))?;
            if canonical(&event) != text {
                return Err(format!("does not print back: {text}"));
            }
            if event.actor().as_str() != "ics" {
                return Err(format!("not the plugin's own: {text}"));
            }
            Ok(event)
        })
        .collect()
}
