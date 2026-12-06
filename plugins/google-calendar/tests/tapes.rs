//! The tapes `suzatary plugin check` cannot read, replayed through the pure sync: `calendar-gone`
//! needs a world that changes between two syncs, and `lapsed-grant` needs the host to refuse a
//! grant and a first sync that fails. A tape is the syncs made against an
//! invented account, in order, each from the cursor the last returned, at a fixed instant. A step
//! lists what Google answers to each request, and what the sync must learn, or why it must fail.
//! A request that is not on the step's list is refused, as the host refuses a place the manifest
//! does not allow.

use chrono::NaiveDateTime;
use google_calendar::read::{Fetched, calendars, occurrences};
use ics::item::{self, INSTANT};
use ics::sync::sync_with;
use serde::Deserialize;

use super::contract::admitted;

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Tape {
    /// The instant the syncs are replayed at.
    at: String,
    steps: Vec<Step>,
}

// `deny_unknown_fields` and `flatten` do not go together: the outcome's own fields are read by
// the outcome.
#[derive(Debug, Deserialize)]
struct Step {
    /// What the step shows, in a sentence.
    note: String,
    /// Each request the sync may make, in the order it makes them.
    answers: Vec<Answer>,
    #[serde(flatten)]
    outcome: Outcome,
}

/// What Google answered, or what the host refused.
#[derive(Debug, Deserialize)]
#[serde(untagged)]
enum Answer {
    Said {
        path: String,
        status: u16,
        body: String,
    },
    Refused {
        path: String,
        refused: String,
    },
}

#[derive(Debug, Deserialize)]
#[serde(untagged)]
enum Outcome {
    /// Each item learned, as `<title> <start>/<end> <status>`, in order.
    Learned {
        learned: Vec<String>,
    },
    Failed {
        fails: String,
    },
}

impl Answer {
    fn path(&self) -> &str {
        let (Answer::Said { path, .. } | Answer::Refused { path, .. }) = self;
        path
    }

    fn fetched(&self) -> Fetched {
        match self {
            Answer::Said { status, body, .. } => Ok((*status, body.clone().into_bytes())),
            Answer::Refused { refused, .. } => Err(refused.clone()),
        }
    }
}

#[test]
fn every_tape_replays_to_what_it_says() {
    let tapes = std::fs::read_dir(concat!(env!("CARGO_MANIFEST_DIR"), "/tests/tapes"))
        .expect("tests/tapes/");
    let mut replayed = 0;
    for entry in tapes {
        let path = entry.expect("an entry").path();
        let text = std::fs::read_to_string(&path).expect("a tape is text");
        let tape: Tape = toml::from_str(&text).unwrap_or_else(|refused| panic!("{refused}"));
        let now = NaiveDateTime::parse_from_str(&tape.at, INSTANT).expect("an instant");
        let at = item::at(now).expect("an instant the store holds");
        let mut cursor: Option<Vec<u8>> = None;
        for (place, step) in tape.steps.iter().enumerate() {
            let shown = format!("{} step {} ({})", path.display(), place + 1, step.note);
            let mut asked = 0;
            let mut get = |wanted: &str| {
                let answer = step
                    .answers
                    .get(asked)
                    .filter(|answer| answer.path() == wanted);
                asked += 1;
                answer.map_or_else(
                    || Err(format!("{wanted} is not on the tape")),
                    Answer::fetched,
                )
            };
            let synced = calendars(&mut get).map(|names| {
                let mut read = |name: &str, window, said: &mut dyn FnMut(String)| {
                    occurrences(&mut get, name, window, said)
                };
                sync_with(cursor.as_deref(), &names, now, &mut read, &mut |_| {})
            });
            assert_eq!(asked, step.answers.len(), "{shown}: requests made");
            match (&step.outcome, synced) {
                (Outcome::Learned { learned }, Ok(synced)) => {
                    let events: Vec<Vec<u8>> =
                        synced.items.iter().map(|item| item.event(at)).collect();
                    admitted(&events).unwrap_or_else(|refused| panic!("{shown}: {refused}"));
                    let said: Vec<String> = synced
                        .items
                        .iter()
                        .map(|item| {
                            let (item::When::Timed { start, end }
                            | item::When::AllDay { start, end }) = &item.when;
                            format!("{} {start}/{end} {}", item.title, item.status.as_str())
                        })
                        .collect();
                    assert_eq!(&said, learned, "{shown}: what it learned");
                    cursor = Some(synced.cursor);
                }
                (Outcome::Failed { fails }, Err(failure)) => {
                    assert_eq!(&failure, fails, "{shown}: why it failed");
                }
                (outcome, synced) => panic!("{shown}: expected {outcome:?}, got {synced:?}"),
            }
        }
        replayed += 1;
    }
    assert!(replayed > 0, "the bundle has no tape");
}
