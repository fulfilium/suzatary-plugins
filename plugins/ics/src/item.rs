//! What the plugin emits: one item per event occurrence, an event of the calendar schema printed
//! by the Prodrome's own printer. [`Item`] is also what the cursor keeps, as JSON private to this plugin.

use chrono::{Datelike, NaiveDateTime, Timelike};

use crate::attendee_name::AttendeeName;
use prodrome_data::literal::{Datetime, ProdromeError, Value, print_literal};
use serde::{Deserialize, Serialize};

/// The schema every item is in, by its content name: the hash of
/// `wit/schemas/calendar.schema`'s text.
pub const SCHEMA: &str = "71d06919a0112e1917770119830bb9e7d9873bd3c0a9ce208760a8f2fed3f868";

/// The most characters of a title, a place or a UID kept.
pub const MAX_TEXT: usize = 500;

/// How many attendees, by their place in the feed, may be named.
pub const MAX_ATTENDEES: usize = 50;

/// A span of UTC time, `[from, to)`.
pub type Window = (NaiveDateTime, NaiveDateTime);

/// One occurrence of one event.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Item {
    /// The credential the feed was read through, which names the calendar, never its URL.
    pub calendar: String,
    /// The event's `UID`.
    pub uid: String,
    /// The original start, `YYYYMMDDTHHMMSSZ` or `YYYYMMDD`, so a moved instance is still itself.
    pub occurrence: String,
    /// `SUMMARY`, or `""`.
    pub title: String,
    pub when: When,
    /// `LOCATION`, or `""`.
    pub place: String,
    /// Each `CN` among the first [`MAX_ATTENDEES`] attendees that is an attendee's name: never an
    /// address, given as a name or as `mailto:`.
    pub attendees: Vec<String>,
    /// How many other attendees there are: no `CN`, one that is not a name, or past the first.
    pub unnamed: u32,
    /// `STATUS`.
    pub status: Status,
}

/// When an occurrence is: a span of UTC instants, or of whole days.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case", deny_unknown_fields)]
pub enum When {
    /// From `start` until `end`, both `YYYY-MM-DDTHH:MM:SSZ`, the end at or after the start.
    Timed { start: String, end: String },
    /// From the day `start` until the day before `end`, both `YYYY-MM-DD`.
    AllDay {
        start: String,
        /// The day after the last.
        end: String,
    },
}

/// `STATUS`, `CONFIRMED` when the feed says nothing.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Status {
    /// It is happening.
    Confirmed,
    /// It may happen.
    Tentative,
    /// It is not happening: cancelled in the feed, or gone from it.
    Cancelled,
}

/// How a [`When::Timed`] spells an instant.
pub const INSTANT: &str = "%Y-%m-%dT%H:%M:%SZ";

/// How a [`When::AllDay`] spells a day.
pub const DAY: &str = "%Y-%m-%d";

impl When {
    /// Its start and end as UTC instants, a day read as its midnight.
    #[must_use]
    pub fn span(&self) -> Option<(NaiveDateTime, NaiveDateTime)> {
        let instant = |text: &str| NaiveDateTime::parse_from_str(text, INSTANT).ok();
        let day = |text: &str| instant(&format!("{text}T00:00:00Z"));
        match self {
            When::Timed { start, end } => Some((instant(start)?, instant(end)?)),
            When::AllDay { start, end } => Some((day(start)?, day(end)?)),
        }
    }
}

impl Status {
    /// Its spelling, one of the declaration's alternatives.
    #[must_use]
    pub fn as_str(self) -> &'static str {
        match self {
            Status::Confirmed => "confirmed",
            Status::Tentative => "tentative",
            Status::Cancelled => "cancelled",
        }
    }
}

/// `now` as the store spells an instant.
///
/// # Errors
/// An instant outside the years the store holds.
pub fn at(now: NaiveDateTime) -> Result<Datetime, ProdromeError> {
    let (day, micros) = (now.date(), now.and_utc().timestamp_subsec_micros());
    let (year, month, date) = (day.year(), day.month(), day.day());
    let (hour, minute, second) = (now.hour(), now.minute(), now.second());
    Datetime::new(year, month, date, hour, minute, second, micros)
}

/// The name of the table an instance runs the component as, which the host lends as the one
/// namespace its items may use: their actor is the table's name, and a calendar a plugin names
/// itself is `PLUGIN_<TABLE>_<id>`, the table upper-cased.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Table(String);

impl Table {
    #[must_use]
    pub fn new(name: &str) -> Self {
        Self(name.to_owned())
    }

    /// The actor of every item.
    #[must_use]
    pub fn actor(&self) -> &str {
        &self.0
    }

    /// The name of the calendar `id`.
    #[must_use]
    pub fn calendar(&self, id: &str) -> String {
        format!("{}{id}", self.prefix())
    }

    /// The id of the calendar `name`, or none when it is not a calendar of this table.
    #[must_use]
    pub fn id<'n>(&self, name: &'n str) -> Option<&'n str> {
        name.strip_prefix(&self.prefix())
    }

    fn prefix(&self) -> String {
        format!("PLUGIN_{}_", self.0.to_ascii_uppercase())
    }
}

impl Item {
    /// The event the store learns it by, learned at `at`, in the declaration's field order, with
    /// `table` as its actor.
    #[must_use]
    pub fn event(&self, at: Datetime, table: &Table) -> Vec<u8> {
        let occurrence = format!("{} {} {}", self.calendar, self.occurrence, self.uid);
        let (When::Timed { start, end } | When::AllDay { start, end }) = &self.when;
        let attendees = Value::Tuple(self.attendees.iter().map(Value::str).collect());
        let fields = [
            ("occurrence", Value::str(occurrence)),
            ("at", Value::Datetime(at)),
            ("actor", Value::str(table.actor())),
            ("title", Value::str(&self.title)),
            ("when", Value::str(format!("{start}/{end}"))),
            ("place", Value::str(&self.place)),
            ("attendees", attendees),
            ("unnamed", Value::int(i64::from(self.unnamed))),
            ("status", Value::str(self.status.as_str())),
        ];
        let fields = fields.map(|(name, value)| (name.to_owned(), value));
        print_literal(&Value::call("Learned", fields.into())).into_bytes()
    }

    /// Whether any of it falls in `window`.
    #[must_use]
    pub fn overlaps(&self, (from, to): Window) -> bool {
        let span = self.when.span();
        span.is_some_and(|(start, end)| {
            start < to && (end > from || (end == start && start >= from))
        })
    }
}

/// The first `max` characters of `text`, trimmed, or `None` for none.
#[must_use]
pub fn clipped(text: Option<&str>, max: usize) -> Option<String> {
    let text: String = text?.trim().chars().take(max).collect();
    (!text.is_empty()).then_some(text)
}

/// Each name among the first [`MAX_ATTENDEES`] of `attendees`, each the `CN` its feed gave, if it
/// gave one, that is an attendee's name, and how many others there are: no item names an address,
/// so neither does the cursor.
#[must_use]
pub fn names(attendees: &[Option<&str>]) -> (Vec<String>, u32) {
    let name = |attendee: Option<&str>| {
        let name = AttendeeName::parse(attendee?).ok()?;
        Some(name.as_str().to_owned())
    };
    let names: Vec<String> = attendees
        .iter()
        .take(MAX_ATTENDEES)
        .copied()
        .filter_map(name)
        .collect();
    let unnamed = u32::try_from(attendees.len() - names.len()).unwrap_or(u32::MAX);
    (names, unnamed)
}
