//! The object a calendar insert sink reads: one event of `wit/schemas/event.schema`, parsed once
//! into [`Insert`]. A sink for any calendar provider renders its request from an `Insert`, so what
//! the object means is read here and nowhere else.

use chrono::{NaiveDate, NaiveDateTime};
use prodrome_data::literal::{Table, parse_literal};

use crate::item::{DAY, INSTANT};

/// The one constructor of `wit/schemas/event.schema` and its fields, in the schema's order.
const EVENT: Table = Table(&[(
    "Inserted",
    &[
        "event",
        "at",
        "actor",
        "title",
        "when",
        "place",
        "attendees",
    ],
)]);

/// The request a sink renders: a POST of `body` to `url`.
#[derive(Debug, PartialEq, Eq)]
pub struct Post {
    pub url: String,
    pub body: Vec<u8>,
}

/// One event to insert into the signed-in account's default calendar.
#[derive(Debug, PartialEq, Eq)]
pub struct Insert {
    /// The insert's key, which the provider keeps so that a second insert of the object writes no
    /// second event.
    pub event: String,
    pub title: String,
    pub when: Span,
    /// Empty when the event has no place.
    pub place: String,
    /// Addresses, the guests to invite. Empty when the event is the owner's alone.
    pub attendees: Vec<String>,
}

/// When the event is, as core's `When::print` spells it: `start/end`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Span {
    /// Two UTC instants, the end not before the start.
    Timed {
        start: NaiveDateTime,
        end: NaiveDateTime,
    },
    /// Two days, the end the day after the last, so after the start.
    AllDay { start: NaiveDate, end: NaiveDate },
}

impl Span {
    /// The text `start/end`, or `None` when it is neither a timed span nor an all-day one.
    #[must_use]
    pub fn parse(text: &str) -> Option<Span> {
        let (start, end) = text.split_once('/')?;
        if let (Some(start), Some(end)) = (instant(start), instant(end)) {
            return (start <= end).then_some(Span::Timed { start, end });
        }
        let (start, end) = (day(start)?, day(end)?);
        (start < end).then_some(Span::AllDay { start, end })
    }
}

/// `text` as an instant, only when it is spelt exactly as [`INSTANT`] spells it.
fn instant(text: &str) -> Option<NaiveDateTime> {
    let read = NaiveDateTime::parse_from_str(text, INSTANT).ok()?;
    (read.format(INSTANT).to_string() == text).then_some(read)
}

/// `text` as a day, only when it is spelt exactly as [`DAY`] spells it.
fn day(text: &str) -> Option<NaiveDate> {
    let read = NaiveDate::parse_from_str(text, DAY).ok()?;
    (read.format(DAY).to_string() == text).then_some(read)
}

/// Read the object `object` the core printed.
///
/// # Errors
/// The bytes are not an inserted event, a field is not text, or `when` is not a span. The words
/// never quote the object, because its attendees are addresses.
pub fn read(object: &[u8]) -> Result<Insert, String> {
    let text = std::str::from_utf8(object).map_err(|_| "the object is not text")?;
    let read = parse_literal(text, &EVENT).map_err(|_| "the object is not an inserted event")?;
    let call = read
        .as_call()
        .ok_or("the object is not an inserted event")?;
    let field = |name: &str| {
        call.field(name)
            .ok_or_else(|| format!("the event has no field {name}"))
    };
    let text_field = |name: &str| {
        field(name)?
            .as_str()
            .map(str::to_owned)
            .ok_or_else(|| format!("the event's {name} is not text"))
    };
    let when = text_field("when")?;
    let attendees = field("attendees")?
        .as_tuple()
        .ok_or("the event's attendees are not a list")?
        .iter()
        .map(|guest| guest.as_str().map(str::to_owned))
        .collect::<Option<Vec<_>>>()
        .ok_or("an attendee is not text")?;
    Ok(Insert {
        event: text_field("event")?,
        title: text_field("title")?,
        when: Span::parse(&when).ok_or("`when` is not a span")?,
        place: text_field("place")?,
        attendees,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn at(text: &str) -> NaiveDateTime {
        NaiveDateTime::parse_from_str(text, INSTANT).expect("an instant")
    }

    fn on(text: &str) -> NaiveDate {
        NaiveDate::parse_from_str(text, DAY).expect("a day")
    }

    /// Each spelling core prints reads as its variant, and each text that is not one is refused.
    #[test]
    fn a_span_is_timed_or_all_day() {
        let timed = "2026-10-05T13:00:00Z/2026-10-05T13:30:00Z";
        assert_eq!(
            Span::parse(timed),
            Some(Span::Timed {
                start: at("2026-10-05T13:00:00Z"),
                end: at("2026-10-05T13:30:00Z"),
            })
        );
        let all_day = "2026-10-09/2026-10-11";
        assert_eq!(
            Span::parse(all_day),
            Some(Span::AllDay {
                start: on("2026-10-09"),
                end: on("2026-10-11"),
            })
        );
        // A timed span may be empty; an all-day one ends after its start.
        assert!(Span::parse("2026-10-05T13:00:00Z/2026-10-05T13:00:00Z").is_some());
        for refused in [
            "2026-10-05T13:30:00Z/2026-10-05T13:00:00Z",
            "2026-10-09/2026-10-09",
            "2026-10-11/2026-10-09",
            "2026-10-09/2026-10-11T00:00:00Z",
            "2026-10-05T13:00:00/2026-10-05T13:30:00",
            "2026-10-5/2026-10-11",
            "2026-10-09",
            "2026-10-09/2026-10-11/2026-10-12",
            "next week",
            "",
        ] {
            assert_eq!(Span::parse(refused), None, "{refused}");
        }
    }
}
