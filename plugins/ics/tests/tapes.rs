//! Each tape of the bundle replayed through the pure step, as `plugin-check` replays it through
//! the component: every request is on the tape, every item is admitted, and a second sync from
//! the cursor learns nothing.

use std::collections::BTreeMap;

use chrono::NaiveDateTime;
use ics::item;
use ics::sync::{self, Fetched};
use serde::Deserialize;

use super::contract::admitted;

/// A tape as `plugin-check` reads it.
#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Tape {
    /// The instant the run is replayed at.
    at: String,
    /// The origins the run may reach.
    origins: Vec<String>,
    /// Each credential's name and the URL it holds.
    credentials: BTreeMap<String, String>,
    answers: Vec<Answer>,
}

/// One recorded answer.
#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Answer {
    url: String,
    status: u16,
    body: String,
}

impl Tape {
    /// What the tape answers a request through the credential `name`.
    fn fetch(&self, name: &str) -> Fetched {
        let url = self.credentials.get(name).ok_or("no such credential")?;
        let within = |origin: &String| {
            url.strip_prefix(origin.as_str())
                .is_some_and(|path| path.starts_with('/'))
        };
        if !self.origins.iter().any(within) {
            return Err(format!("{url} is outside the tape's origins"));
        }
        let answer = self.answers.iter().find(|answer| &answer.url == url);
        let answer = answer.ok_or_else(|| format!("{url} is not on the tape"))?;
        Ok((answer.status, answer.body.clone().into_bytes()))
    }
}

#[test]
fn every_tape_replays_to_admitted_items_and_a_second_run_learns_nothing() {
    let tapes = std::fs::read_dir(concat!(env!("CARGO_MANIFEST_DIR"), "/tapes")).expect("tapes/");
    let mut replayed = 0;
    for entry in tapes {
        let path = entry.expect("an entry").path();
        let text = std::fs::read_to_string(&path).expect("a tape is text");
        let tape: Tape = toml::from_str(&text).unwrap_or_else(|refused| panic!("{refused}"));
        let now = NaiveDateTime::parse_from_str(&tape.at, item::INSTANT).expect("an instant");
        let names: Vec<String> = tape.credentials.keys().cloned().collect();
        let mut said = Vec::new();
        let mut run = |cursor: Option<&[u8]>| {
            sync::sync(
                cursor,
                &names,
                now,
                &mut |name| tape.fetch(name),
                &mut |line| {
                    said.push(line);
                },
            )
        };
        let first = run(None);
        let second = run(Some(&first.cursor));
        let at = item::at(now).expect("an instant the store holds");
        let events: Vec<Vec<u8>> = first.items.iter().map(|item| item.event(at)).collect();
        let shown = path.display();
        assert!(!events.is_empty(), "{shown} replays to no item");
        admitted(&events).unwrap_or_else(|refused| panic!("{shown}: {refused}"));
        assert_eq!(second.items, [], "{shown}: the second run learned again");
        assert_eq!(second.cursor, first.cursor, "{shown}: the cursor moved");
        let unread = said.iter().find(|line| line.contains(": not fetched"));
        assert_eq!(unread, None, "{shown}: a request is not on the tape");
        replayed += 1;
    }
    assert!(replayed > 0, "the bundle has no tape");
}
