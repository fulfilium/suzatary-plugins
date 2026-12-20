//! A Google calendar's events as occurrences. Google expands each recurring event itself
//! (`singleEvents`), so an event is already one occurrence and no rule is read here.

use std::collections::BTreeMap;

use chrono::{DateTime, NaiveDate, NaiveDateTime, Utc};
use ics::item::{DAY, INSTANT, Item, MAX_TEXT, Status, Table, When, Window, clipped, names};
use ics::rest::{Calendars, Listed};
use percent_encoding::{NON_ALPHANUMERIC, utf8_percent_encode};
use serde::Deserialize;

/// The origin every request goes to.
pub const ORIGIN: &str = "https://www.googleapis.com";

/// What one request came back as: a status and a body, or the host's refusal.
pub type Fetched = Result<(u16, Vec<u8>), String>;

/// A request, as a path and query under [`ORIGIN`].
pub type Get<'g> = dyn FnMut(&str) -> Fetched + 'g;

/// Pages of events read from one calendar, at 250 events each: the most occurrences one calendar
/// emits, as the iCal feed's reader bounds them.
const MAX_PAGES: usize = 8;

/// The ids of Google's public calendars (holidays, contacts' birthdays) end in this. No person's
/// entries are on them, so they are read though the account does not own them.
const PUBLIC_SUFFIX: &str = "@group.v.calendar.google.com";

/// The calendars the account owns, and Google's public ones, named under `table` from the account's
/// primary calendar, whose id is the account's address. A calendar another person shared with the
/// account is not read: what the account attends there is also on a calendar it owns.
///
/// # Errors
/// Google or the host refuses the request, its answer is not a calendar list, or the list has no
/// primary calendar.
pub fn calendars(get: &mut Get<'_>, table: &Table) -> Result<Calendars, String> {
    #[derive(Deserialize)]
    struct List {
        #[serde(default)]
        items: Vec<Entry>,
        #[serde(rename = "nextPageToken")]
        next: Option<String>,
    }
    #[derive(Deserialize)]
    struct Entry {
        id: String,
        /// The calendar's name.
        summary: Option<String>,
        #[serde(default)]
        primary: bool,
        #[serde(rename = "accessRole")]
        role: Role,
    }
    #[derive(Deserialize)]
    #[serde(rename_all = "camelCase")]
    enum Role {
        Owner,
        #[serde(other)]
        Otherwise,
    }
    let list: List = json(get(
        "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250",
    )?)?;
    if list.next.is_some() {
        return Err("the account lists more than 250 calendars".to_owned());
    }
    let account = table.account(
        &list
            .items
            .iter()
            .find(|entry| entry.primary)
            .ok_or("the calendar list has no primary calendar")?
            .id,
    );
    Ok(list
        .items
        .into_iter()
        .filter(|entry| matches!(entry.role, Role::Owner) || entry.id.ends_with(PUBLIC_SUFFIX))
        .map(|entry| {
            let name = if entry.primary {
                account.primary()
            } else {
                account.other(&entry.id)
            };
            (name, Listed::new(entry.id, entry.summary.as_deref()))
        })
        .collect())
}

/// The occurrences in `window` of the calendar `name` (one of `calendars`), or why they could not
/// be read.
///
/// # Errors
/// Google or the host refuses a request, or an answer is not a list of events.
pub fn occurrences(
    get: &mut Get<'_>,
    calendars: &Calendars,
    name: &str,
    window: Window,
    said: &mut dyn FnMut(String),
) -> Result<Vec<Item>, String> {
    #[derive(Deserialize)]
    struct Events {
        #[serde(default)]
        items: Vec<Event>,
        #[serde(rename = "nextPageToken")]
        next: Option<String>,
    }
    let Listed { id, name: called } = calendars
        .get(name)
        .ok_or("not a calendar of this account")?;
    let span = |at: NaiveDateTime| {
        utf8_percent_encode(&format!("{}", at.format(INSTANT)), NON_ALPHANUMERIC).to_string()
    };
    let base = format!(
        "/calendar/v3/calendars/{}/events?singleEvents=true&orderBy=startTime&maxResults=250&fields={}&timeMin={}&timeMax={}",
        utf8_percent_encode(id, NON_ALPHANUMERIC),
        utf8_percent_encode(EVENT_FIELDS, NON_ALPHANUMERIC),
        span(window.0),
        span(window.1),
    );
    let mut found: BTreeMap<(String, String), Item> = BTreeMap::new();
    let mut page = String::new();
    for _ in 0..MAX_PAGES {
        let events: Events = json(get(&format!("{base}{page}"))?)?;
        for event in events.items {
            if event.declined() {
                continue;
            }
            match event.item(name, called) {
                Ok(item) => {
                    found.insert((item.uid.clone(), item.occurrence.clone()), item);
                }
                Err(why) => said(format!("event {}: left out: {why}", event.id)),
            }
        }
        match events.next {
            Some(token) => {
                page = format!(
                    "&pageToken={}",
                    utf8_percent_encode(&token, NON_ALPHANUMERIC)
                );
            }
            None => return Ok(found.into_values().collect()),
        }
    }
    said(format!(
        "more than {MAX_PAGES} pages of events: the rest are left out"
    ));
    Ok(found.into_values().collect())
}

fn json<T: serde::de::DeserializeOwned>((status, body): (u16, Vec<u8>)) -> Result<T, String> {
    if status != 200 {
        return Err(format!("Google answered {status}"));
    }
    serde_json::from_slice(&body).map_err(|why| format!("not the answer expected: {why}"))
}

/// The fields of an events page that [`Event`] and `Events` decode, in Google's `fields` syntax.
/// Without it Google sends every field of every event, and a page of events with large bodies
/// exceeds the host's cap on an answer.
const EVENT_FIELDS: &str = "items(id,iCalUID,status,summary,location,start(date,dateTime),end(date,dateTime),originalStartTime(date,dateTime),attendees(displayName,self,responseStatus)),nextPageToken";

/// One event as Google spells it.
#[derive(Debug, Deserialize)]
struct Event {
    id: String,
    #[serde(rename = "iCalUID")]
    uid: Option<String>,
    status: Option<String>,
    summary: Option<String>,
    location: Option<String>,
    start: Option<Moment>,
    end: Option<Moment>,
    /// For an instance of a recurring event, the start the series gave it.
    #[serde(rename = "originalStartTime")]
    original: Option<Moment>,
    #[serde(default)]
    attendees: Vec<Guest>,
}

#[derive(Debug, Deserialize)]
struct Guest {
    #[serde(rename = "displayName")]
    name: Option<String>,
    /// Whether this guest is the account.
    #[serde(rename = "self", default)]
    own: bool,
    #[serde(rename = "responseStatus")]
    response: Option<Answer>,
}

#[derive(Debug, Clone, Copy, Deserialize)]
#[serde(rename_all = "camelCase")]
enum Answer {
    Declined,
    #[serde(other)]
    Otherwise,
}

/// A start or an end: an instant, or a whole day.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize)]
#[serde(try_from = "RawMoment")]
enum Moment {
    At(NaiveDateTime),
    Day(NaiveDate),
}

#[derive(Deserialize)]
struct RawMoment {
    #[serde(rename = "dateTime")]
    at: Option<String>,
    date: Option<String>,
}

impl TryFrom<RawMoment> for Moment {
    type Error = String;

    fn try_from(raw: RawMoment) -> Result<Self, Self::Error> {
        match (raw.at, raw.date) {
            (Some(at), None) => {
                let at = DateTime::parse_from_rfc3339(&at).map_err(|why| why.to_string())?;
                Ok(Moment::At(at.with_timezone(&Utc).naive_utc()))
            }
            (None, Some(day)) => NaiveDate::parse_from_str(&day, DAY)
                .map(Moment::Day)
                .map_err(|why| why.to_string()),
            (_, _) => Err("a moment is a dateTime or a date".to_owned()),
        }
    }
}

impl Moment {
    /// The original start's spelling in an item's occurrence, as the iCal reader spells it.
    fn key(self) -> String {
        match self {
            Moment::At(at) => at.format("%Y%m%dT%H%M%SZ").to_string(),
            Moment::Day(day) => day.format("%Y%m%d").to_string(),
        }
    }
}

impl Event {
    /// Whether the account declined the event: it is not the account's to act on.
    fn declined(&self) -> bool {
        self.attendees
            .iter()
            .any(|guest| guest.own && matches!(guest.response, Some(Answer::Declined)))
    }

    /// The item for `calendar`, or why the event is left out.
    fn item(&self, calendar: &str, name: &str) -> Result<Item, String> {
        let (Some(start), Some(end)) = (self.start, self.end) else {
            return Err("it has no start or no end".to_owned());
        };
        let when = match (start, end) {
            (Moment::At(start), Moment::At(end)) if start <= end => When::Timed {
                start: start.format(INSTANT).to_string(),
                end: end.format(INSTANT).to_string(),
            },
            (Moment::Day(start), Moment::Day(end)) if start < end => When::AllDay {
                start: start.format(DAY).to_string(),
                end: end.format(DAY).to_string(),
            },
            (_, _) => return Err("its start and end are not one span".to_owned()),
        };
        let status = match self.status.as_deref() {
            Some("cancelled") => Status::Cancelled,
            Some("tentative") => Status::Tentative,
            Some(_) | None => Status::Confirmed,
        };
        let guests: Vec<Option<&str>> = self
            .attendees
            .iter()
            .map(|guest| guest.name.as_deref())
            .collect();
        let (attendees, unnamed) = names(&guests);
        Ok(Item {
            calendar: calendar.to_owned(),
            uid: clipped(Some(self.uid.as_deref().unwrap_or(&self.id)), MAX_TEXT)
                .unwrap_or_default(),
            occurrence: self.original.unwrap_or(start).key(),
            title: clipped(self.summary.as_deref(), MAX_TEXT).unwrap_or_default(),
            when,
            place: clipped(self.location.as_deref(), MAX_TEXT).unwrap_or_default(),
            attendees,
            unnamed,
            status,
            name: name.to_owned(),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The names are a stored format: the core reads them back.
    #[test]
    fn calendars_are_named_as_the_core_names_them() {
        let list = br#"{"items":[
            {"id":"en.ada#holiday@group.v.calendar.example.test","accessRole":"owner"},
            {"id":"ada@example.test","summary":"Ada","primary":true,"accessRole":"owner"}]}"#;
        let mut get = |_: &str| Ok((200, list.to_vec()));
        let found = calendars(&mut get, &Table::new("google")).unwrap();
        assert_eq!(
            found.names(),
            [
                "PLUGIN_GOOGLE_ADA_AT_EXAMPLE_TEST",
                "PLUGIN_GOOGLE_ADA_AT_EXAMPLE_TEST_68724291",
            ]
        );
        let called = |name| found.get(name).map(|listed| listed.name.as_str());
        assert_eq!(called("PLUGIN_GOOGLE_ADA_AT_EXAMPLE_TEST"), Some("Ada"));
        assert_eq!(
            called("PLUGIN_GOOGLE_ADA_AT_EXAMPLE_TEST_68724291"),
            Some("")
        );
    }
}
