//! A Microsoft calendar's events as occurrences. `calendarView` expands each recurring event
//! itself, so an event is already one occurrence and no rule is read here.

use std::collections::BTreeMap;

use chrono::{NaiveDate, NaiveDateTime};
use ics::item::{DAY, INSTANT, Item, MAX_TEXT, Status, Table, When, Window, clipped, names};
use ics::rest::{Calendars, Get, Listed, Page, Reached, paged};
use percent_encoding::{NON_ALPHANUMERIC, utf8_percent_encode};
use serde::Deserialize;

/// The origin every request goes to.
pub const ORIGIN: &str = "https://graph.microsoft.com";

/// What the answers are called in an error.
const SERVICE: &str = "Graph";

/// The fields of an event this plugin reads, and so the only ones Graph sends.
const SELECT: &str = "id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees";

/// The calendars the account owns, each under the name its items are made under, with Graph's id and name. The account's address is
/// the owner of its default calendar; a calendar another person shared with the account has
/// another owner and is not read, since what the account attends there is also on a calendar it
/// owns.
///
/// # Errors
/// Graph or the host refuses a request, an answer is not a calendar list, or the list is longer
/// than [`ics::rest::MAX_PAGES`] pages, or the list has no default calendar.
pub fn calendars(get: &mut Get<'_>, table: &Table) -> Result<Calendars, String> {
    #[derive(Deserialize)]
    struct Entry {
        id: String,
        name: Option<String>,
        owner: Option<Owner>,
        #[serde(rename = "isDefaultCalendar", default)]
        default: bool,
    }
    #[derive(Deserialize)]
    struct Owner {
        address: Option<String>,
    }
    let first = "/v1.0/me/calendars?$select=id,name,owner,isDefaultCalendar&$top=100".to_owned();
    let (entries, reached) = paged(get, SERVICE, first, |body| page(body, |entry: Entry| entry))?;
    match reached {
        Reached::End => {
            let owner = |entry: &Entry| entry.owner.as_ref()?.address.clone();
            let account = entries
                .iter()
                .find(|entry| entry.default)
                .and_then(owner)
                .ok_or("the calendar list has no default calendar with an owner")?;
            Ok(entries
                .iter()
                .filter(|entry| owner(entry).is_some_and(|it| it.eq_ignore_ascii_case(&account)))
                .map(|entry| {
                    let listed = Listed::new(entry.id.clone(), entry.name.as_deref());
                    (table.calendar(&entry.id), listed)
                })
                .collect())
        }
        Reached::Limit => Err("the account lists more calendars than are read".to_owned()),
    }
}

/// The occurrences in `window` of the calendar `name` ([`calendars`] made it), or why they could
/// not be read.
///
/// # Errors
/// Graph or the host refuses a request, or an answer is not a list of events.
pub fn occurrences(
    get: &mut Get<'_>,
    calendars: &Calendars,
    name: &str,
    window: Window,
    said: &mut dyn FnMut(String),
) -> Result<Vec<Item>, String> {
    let Listed { id, name: called } = calendars
        .get(name)
        .ok_or("not a calendar of this account")?;
    let span = |at: NaiveDateTime| {
        utf8_percent_encode(&format!("{}", at.format(INSTANT)), NON_ALPHANUMERIC).to_string()
    };
    let first = format!(
        "/v1.0/me/calendars/{}/calendarView?startDateTime={}&endDateTime={}&$top=250&$select={SELECT}",
        utf8_percent_encode(id, NON_ALPHANUMERIC),
        span(window.0),
        span(window.1),
    );
    let (events, reached) = paged(get, SERVICE, first, |body| page(body, |event: Event| event))?;
    let mut found: BTreeMap<(String, String), Item> = BTreeMap::new();
    for event in events.into_iter().filter(|event| !event.declined()) {
        match event.item(name, called) {
            Ok(item) => {
                found.insert((item.uid.clone(), item.occurrence.clone()), item);
            }
            Err(why) => said(format!("event {}: left out: {why}", event.id)),
        }
    }
    match reached {
        Reached::End => {}
        Reached::Limit => said(format!(
            "more than {} pages of events: the rest are left out",
            ics::rest::MAX_PAGES
        )),
    }
    Ok(found.into_values().collect())
}

/// One page of a list: its `value`, each entry as `T` reads it, and the next page's path and query
/// where Graph gave a link to it. A link is an absolute URL of [`ORIGIN`], and nothing else is
/// followed.
fn page<T: serde::de::DeserializeOwned, U>(
    body: &[u8],
    entry: impl Fn(T) -> U,
) -> Result<Page<U>, String> {
    #[derive(Deserialize)]
    struct Raw<T> {
        value: Vec<T>,
        #[serde(rename = "@odata.nextLink")]
        next: Option<String>,
    }
    let raw: Raw<T> =
        serde_json::from_slice(body).map_err(|why| format!("not the answer expected: {why}"))?;
    let next = raw
        .next
        .map(|link| {
            link.strip_prefix(ORIGIN)
                .filter(|path| path.starts_with('/'))
                .map(str::to_owned)
                .ok_or_else(|| "a next page that is not on Graph".to_owned())
        })
        .transpose()?;
    Ok(Page {
        items: raw.value.into_iter().map(entry).collect(),
        next,
    })
}

/// One event as Graph spells it.
#[derive(Debug, Deserialize)]
struct Event {
    id: String,
    /// The same for every occurrence of a recurring event, and for the event in each calendar
    /// it is on.
    #[serde(rename = "iCalUId")]
    uid: Option<String>,
    /// The key an insert sink gave the event. It is the uid, so the read-back finds the insert.
    #[serde(rename = "transactionId")]
    transaction: Option<String>,
    subject: Option<String>,
    location: Option<Place>,
    start: Option<Stamp>,
    end: Option<Stamp>,
    #[serde(rename = "isAllDay", default)]
    all_day: bool,
    #[serde(rename = "isCancelled", default)]
    cancelled: bool,
    #[serde(rename = "showAs")]
    show_as: Option<ShowAs>,
    #[serde(rename = "responseStatus")]
    response: Option<Response>,
    /// For an occurrence or an exception of a recurring event, the start the series gave it.
    #[serde(rename = "originalStart")]
    original: Option<String>,
    #[serde(default)]
    attendees: Vec<Guest>,
}

#[derive(Debug, Deserialize)]
struct Place {
    #[serde(rename = "displayName")]
    name: Option<String>,
}

#[derive(Debug, Deserialize)]
struct Guest {
    #[serde(rename = "emailAddress")]
    address: Option<GuestAddress>,
}

#[derive(Debug, Deserialize)]
struct GuestAddress {
    name: Option<String>,
}

/// How the event shows on the calendar: only a tentative one changes the item.
#[derive(Debug, Clone, Copy, Deserialize)]
#[serde(rename_all = "camelCase")]
enum ShowAs {
    Tentative,
    #[serde(other)]
    Otherwise,
}

/// The account's own answer to the invitation: a tentative one changes the item, and a declined
/// one leaves the event out.
#[derive(Debug, Deserialize)]
struct Response {
    response: Option<Answer>,
}

#[derive(Debug, Clone, Copy, Deserialize)]
#[serde(rename_all = "camelCase")]
enum Answer {
    TentativelyAccepted,
    Declined,
    #[serde(other)]
    Otherwise,
}

/// A start or an end as Graph spells it: the time in a zone, without an offset.
#[derive(Debug, Deserialize)]
struct Stamp {
    #[serde(rename = "dateTime")]
    at: String,
    #[serde(rename = "timeZone")]
    zone: String,
}

impl Stamp {
    /// The instant, which the request asks Graph to give in UTC.
    fn utc(&self) -> Result<NaiveDateTime, String> {
        if self.zone != "UTC" {
            return Err(format!("a time in {}, not UTC", self.zone));
        }
        NaiveDateTime::parse_from_str(&self.at, "%Y-%m-%dT%H:%M:%S%.f")
            .map_err(|why| format!("{}: {why}", self.at))
    }
}

/// The span of an event: instants, or whole days.
enum Span {
    Timed {
        start: NaiveDateTime,
        end: NaiveDateTime,
    },
    Days {
        start: NaiveDate,
        end: NaiveDate,
    },
}

impl Span {
    fn when(&self) -> When {
        match self {
            Span::Timed { start, end } => When::Timed {
                start: start.format(INSTANT).to_string(),
                end: end.format(INSTANT).to_string(),
            },
            Span::Days { start, end } => When::AllDay {
                start: start.format(DAY).to_string(),
                end: end.format(DAY).to_string(),
            },
        }
    }

    /// The item's occurrence: the original start, or the start where there is none, spelt as the
    /// iCal reader spells it.
    fn occurrence(&self, original: Option<NaiveDateTime>) -> String {
        match self {
            Span::Timed { start, .. } => original
                .unwrap_or(*start)
                .format("%Y%m%dT%H%M%SZ")
                .to_string(),
            Span::Days { start, .. } => original
                .map_or(*start, |at| at.date())
                .format("%Y%m%d")
                .to_string(),
        }
    }
}

impl Event {
    /// Whether the account declined the event: it is not the account's to act on.
    fn declined(&self) -> bool {
        matches!(
            self.response.as_ref().and_then(|status| status.response),
            Some(Answer::Declined)
        )
    }

    /// The item for `calendar`, or why the event is left out.
    fn item(&self, calendar: &str, name: &str) -> Result<Item, String> {
        let (Some(start), Some(end)) = (&self.start, &self.end) else {
            return Err("it has no start or no end".to_owned());
        };
        let (start, end) = (start.utc()?, end.utc()?);
        let span = if self.all_day {
            let (start, end) = (start.date(), end.date());
            if start >= end {
                return Err("its start and end are not one span".to_owned());
            }
            Span::Days { start, end }
        } else {
            if start > end {
                return Err("its start and end are not one span".to_owned());
            }
            Span::Timed { start, end }
        };
        let original = self
            .original
            .as_deref()
            .map(|at| {
                chrono::DateTime::parse_from_rfc3339(at)
                    .map(|at| at.naive_utc())
                    .map_err(|why| format!("{at}: {why}"))
            })
            .transpose()?;
        let shown = matches!(self.show_as, Some(ShowAs::Tentative));
        let answered = matches!(
            self.response.as_ref().and_then(|status| status.response),
            Some(Answer::TentativelyAccepted)
        );
        let status = if self.cancelled {
            Status::Cancelled
        } else if shown || answered {
            Status::Tentative
        } else {
            Status::Confirmed
        };
        let guests: Vec<Option<&str>> = self
            .attendees
            .iter()
            .map(|guest| guest.address.as_ref()?.name.as_deref())
            .collect();
        let (attendees, unnamed) = names(&guests);
        let place = self
            .location
            .as_ref()
            .and_then(|place| place.name.as_deref());
        Ok(Item {
            calendar: calendar.to_owned(),
            uid: clipped(
                Some(
                    self.transaction
                        .as_deref()
                        .or(self.uid.as_deref())
                        .unwrap_or(&self.id),
                ),
                MAX_TEXT,
            )
            .unwrap_or_default(),
            occurrence: span.occurrence(original),
            title: clipped(self.subject.as_deref(), MAX_TEXT).unwrap_or_default(),
            when: span.when(),
            place: clipped(place, MAX_TEXT).unwrap_or_default(),
            attendees,
            unnamed,
            status,
            name: name.to_owned(),
        })
    }
}
