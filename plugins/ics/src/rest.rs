//! What a calendar read over a REST API needs whatever the API is: the request as a path and
//! query, an answer that must be a 200 of one JSON shape, and a list read page by page up to a
//! bound. Google's and Microsoft's readers differ in their paths and their events, not in this.

use std::collections::BTreeMap;

use crate::item::{MAX_TEXT, clipped};
use crate::sync::Fetched;

/// A request, as a path and query under the API's origin.
pub type Get<'g> = dyn FnMut(&str) -> Fetched + 'g;

/// Pages read from one list: at 250 entries each, the most occurrences one calendar emits, as the
/// iCal feed's reader bounds them.
pub const MAX_PAGES: usize = 8;

/// A page of a list, as `read_page` of [`paged`] parses it.
pub struct Page<T> {
    pub items: Vec<T>,
    /// The path and query of the next page, or none on the last.
    pub next: Option<String>,
}

/// How far [`paged`] read.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Reached {
    /// The last page.
    End,
    /// [`MAX_PAGES`] pages, with more left.
    Limit,
}

/// A calendar as its provider lists it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Listed {
    /// The provider's id, which its requests are made under.
    pub id: String,
    /// The provider's name for the calendar, clipped to [`MAX_TEXT`], or `""` when it has none.
    pub name: String,
}

impl Listed {
    /// The calendar `id`, which the provider calls `name` if it calls it anything.
    #[must_use]
    pub fn new(id: String, name: Option<&str>) -> Self {
        Self {
            id,
            name: clipped(name, MAX_TEXT).unwrap_or_default(),
        }
    }
}

/// The calendars an account lists and reads, each under the name its items are made under.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Calendars(BTreeMap<String, Listed>);

impl FromIterator<(String, Listed)> for Calendars {
    fn from_iter<I: IntoIterator<Item = (String, Listed)>>(calendars: I) -> Self {
        Self(calendars.into_iter().collect())
    }
}

impl Calendars {
    /// The names its items are made under.
    #[must_use]
    pub fn names(&self) -> Vec<String> {
        self.0.keys().cloned().collect()
    }

    /// The calendar made under `name`.
    #[must_use]
    pub fn get(&self, name: &str) -> Option<&Listed> {
        self.0.get(name)
    }
}

/// The one grant a sync reads through.
///
/// # Errors
/// There is not exactly one credential.
pub fn one_grant(credentials: &[String]) -> Result<&String, String> {
    match credentials {
        [grant] => Ok(grant),
        _ => Err(format!(
            "expected the one grant to read, got {credentials:?}"
        )),
    }
}

/// The body of a 200 answer from `service`, parsed by `parse`.
///
/// # Errors
/// The host refuses the request, the answer is not a 200, or `parse` refuses its body.
pub fn answer<T>(
    service: &str,
    fetched: Fetched,
    parse: impl FnOnce(&[u8]) -> Result<T, String>,
) -> Result<T, String> {
    match fetched? {
        (200, body) => parse(&body),
        (status, _) => Err(format!("{service} answered {status}")),
    }
}

/// Every entry of the list that starts at `first`, in order, each page read by `read_page`.
///
/// # Errors
/// A request is refused or not answered with a 200, or a page cannot be read.
pub fn paged<T>(
    get: &mut Get<'_>,
    service: &str,
    first: String,
    read_page: impl Fn(&[u8]) -> Result<Page<T>, String>,
) -> Result<(Vec<T>, Reached), String> {
    let mut found = Vec::new();
    let mut path = first;
    for _ in 0..MAX_PAGES {
        let page = answer(service, get(&path), &read_page)?;
        found.extend(page.items);
        match page.next {
            Some(next) => path = next,
            None => return Ok((found, Reached::End)),
        }
    }
    Ok((found, Reached::Limit))
}
