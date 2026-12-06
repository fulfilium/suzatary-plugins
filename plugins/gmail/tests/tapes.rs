//! The tapes `suzatary plugin check` cannot read, replayed through the pure pull, and the cursors,
//! `searched` lines and messages its steps assert, which core's tape does not: `history-window`
//! needs a window the tape sets, `backfill-pages` stops a first pull part-way, which the
//! idempotent law refuses, `lapsed-grant` needs the host to refuse a grant part-way through a
//! run, and `history-records`, `history-dropped` and `older-and-junk` keep what each pull took,
//! said and returned. A tape is the pulls made against an
//! invented mailbox, in order, each from the cursor the last returned. A step lists what Google
//! answers to each request, and what the pull must take, say and return, or why it must fail.
//! A request that is not on the step's list is refused, as the host refuses a place the manifest
//! does not allow.

use std::num::NonZeroUsize;

use base64::Engine as _;
use gmail::cursor::Cursor;
use gmail::pull::{Ask, Day, Fetched, Message, Seen, Term, WINDOW, pull};
use serde::Deserialize;

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Tape {
    /// The cursor the first step starts from, when it is not the first pull.
    from: Option<Cursor>,
    steps: Vec<Step>,
}

// `deny_unknown_fields` and `flatten` do not go together: the outcome's own fields are read by
// the outcome.
#[derive(Debug, Deserialize)]
struct Step {
    /// What the step shows, in a sentence.
    note: String,
    ask: Request,
    /// How many messages the pull may take; 50 when the step says nothing.
    window: Option<NonZeroUsize>,
    /// Each request the pull may make, in the order it makes them.
    answers: Vec<Answer>,
    #[serde(flatten)]
    outcome: Outcome,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "lowercase")]
enum Request {
    /// From this day, `YYYY-MM-DD`.
    Routine(String),
    /// Messages that hold each of these.
    Older(Vec<Text>),
    Junk,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "lowercase")]
enum Text {
    Sender(String),
    Subject(String),
}

/// What Google answered, or what the host refused.
#[derive(Debug, Deserialize)]
#[serde(untagged)]
enum Answer {
    Said {
        path: String,
        status: u16,
        /// The JSON body. When `raw` is there, the plugin is given it as the body's `raw`,
        /// in base64url, so the tape stays readable.
        body: String,
        raw: Option<String>,
    },
    Refused {
        path: String,
        refused: String,
    },
}

#[derive(Debug, Deserialize)]
#[serde(untagged)]
enum Outcome {
    Pulled {
        takes: Vec<Taken>,
        searched: Vec<String>,
        cursor: Cursor,
    },
    Failed {
        fails: String,
    },
}

#[derive(Debug, Deserialize, PartialEq, Eq)]
#[serde(deny_unknown_fields)]
struct Taken {
    leaf: String,
    seen: String,
    raw: String,
}

fn day(text: &str) -> Day {
    let mut parts = text.split('-');
    let mut next = || parts.next().expect("a part of the day");
    Day {
        year: next().parse().expect("a year"),
        month: next().parse().expect("a month"),
        day: next().parse().expect("a day"),
    }
}

impl Request {
    fn ask(&self) -> Ask {
        match self {
            Request::Routine(text) => Ask::Routine(day(text)),
            Request::Older(texts) => Ask::Older(
                texts
                    .iter()
                    .map(|text| match text {
                        Text::Sender(text) => Term::Sender(text.clone()),
                        Text::Subject(text) => Term::Subject(text.clone()),
                    })
                    .collect(),
            ),
            Request::Junk => Ask::Junk,
        }
    }
}

impl Answer {
    fn path(&self) -> &str {
        let (Answer::Said { path, .. } | Answer::Refused { path, .. }) = self;
        path
    }

    fn fetched(&self) -> Fetched {
        match self {
            Answer::Said {
                status, body, raw, ..
            } => {
                let mut json: serde_json::Value = serde_json::from_str(body).expect("JSON");
                if let Some(raw) = raw {
                    let encoded = base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(raw);
                    json["raw"] = encoded.into();
                }
                Ok((*status, json.to_string().into_bytes()))
            }
            Answer::Refused { refused, .. } => Err(refused.clone()),
        }
    }
}

fn taken(message: &Message) -> Taken {
    Taken {
        leaf: message.leaf.to_owned(),
        seen: match message.seen {
            Seen::Unseen => "unseen",
            Seen::Seen => "seen",
        }
        .to_owned(),
        raw: String::from_utf8(message.raw.clone()).expect("a tape holds text"),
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
        let mut cursor = tape
            .from
            .as_ref()
            .map(|from| from.to_bytes().expect("a cursor"));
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
            let pulled = pull(
                &mut get,
                &step.ask.ask(),
                cursor.as_deref(),
                step.window.unwrap_or(WINDOW),
            );
            assert_eq!(asked, step.answers.len(), "{shown}: requests made");
            match (&step.outcome, pulled) {
                (
                    Outcome::Pulled {
                        takes,
                        searched,
                        cursor: after,
                    },
                    Ok(pulled),
                ) => {
                    let messages: Vec<Taken> = pulled.messages.iter().map(taken).collect();
                    assert_eq!(&messages, takes, "{shown}: what it took");
                    assert_eq!(&pulled.searched, searched, "{shown}: what it said");
                    let returned = Cursor::parse(&pulled.cursor).expect("a cursor");
                    assert_eq!(&returned, after, "{shown}: its cursor");
                    cursor = Some(pulled.cursor);
                }
                (Outcome::Failed { fails }, Err(failure)) => {
                    assert_eq!(&failure.to_string(), fails, "{shown}: why it failed");
                }
                (outcome, pulled) => panic!("{shown}: expected {outcome:?}, got {pulled:?}"),
            }
        }
        replayed += 1;
    }
    assert!(replayed > 0, "the bundle has no tape");
}
