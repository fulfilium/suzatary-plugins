//! The contract as `wit/` vendors it: what an item must be for the host to admit it.

use ics::item::SCHEMA;
use prodrome_data::event::{canonical, parse_event};
use prodrome_data::schema::Schema as _;
use prodrome_declared::{Declaration, Declared};

/// The calendar's reading schema, which `google-calendar.schema` links to.
const CALENDAR: &str = include_str!("../google-calendar.schema");

/// Each event as the contract reads it: an event of the calendar's schema, under the name
/// [`SCHEMA`], that prints back to its own bytes and says the plugin `google` wrote it.
pub fn admitted(events: &[Vec<u8>]) -> Result<(), String> {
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
        if event.actor().as_str() != "google" {
            return Err(format!("not the plugin's own: {text}"));
        }
        Ok(())
    })
}
