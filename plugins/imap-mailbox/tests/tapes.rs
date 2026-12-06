//! The tape `suzatary plugin check` cannot read, replayed through the pure pull: a window the tape
//! sets, mail that arrives between two pulls, and a folder replaced between them. It also holds
//! the junk sweep and the older search, whose filter core's scripted server does not apply. A tape is a scripted IMAP server and
//! the pulls made against it, in order, each from the cursor the last returned. Every step says
//! what the server did first, and what the pull must take, say and return.

use std::num::NonZeroUsize;

use imap_mailbox::cursor::Cursor;
use imap_mailbox::pull::{Ask, pull};
use serde::Deserialize;

use super::scripted::{Held, Key, Mailbox, Scripted};

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Tape {
    folders: Vec<Mailbox>,
    steps: Vec<Step>,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Step {
    /// What the step shows, in a sentence.
    note: String,
    /// Folders the server replaces before the pull: a new generation, or new mail.
    #[serde(default)]
    reset: Vec<Mailbox>,
    #[serde(default)]
    arrive: Vec<Arrival>,
    ask: Request,
    window: usize,
    /// Each message taken, as `<folder> <uid>`, in order.
    takes: Vec<String>,
    searched: Vec<String>,
    cursor: Cursor,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Arrival {
    folder: String,
    #[serde(flatten)]
    held: Held,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "lowercase")]
enum Request {
    /// From this day.
    Routine(String),
    /// Messages that hold each of these texts.
    Older(Vec<String>),
    Junk,
}

impl Request {
    fn ask(&self) -> Ask<Key> {
        match self {
            Request::Routine(day) => Ask::Routine(Key::Since(day.clone())),
            Request::Older(texts) => Ask::Older(texts.iter().cloned().map(Key::Text).collect()),
            Request::Junk => Ask::Junk,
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
        let mut server = Scripted::of(tape.folders);
        let mut cursor: Option<Vec<u8>> = None;
        for (place, step) in tape.steps.iter().enumerate() {
            let shown = format!("{} step {} ({})", path.display(), place + 1, step.note);
            for replaced in &step.reset {
                let at = server
                    .folders
                    .iter()
                    .position(|held| held.name == replaced.name);
                server.folders[at.expect("a folder of the tape")] = replaced.clone();
            }
            for arrival in &step.arrive {
                let held = server
                    .folders
                    .iter_mut()
                    .find(|held| held.name == arrival.folder);
                held.expect("a folder of the tape")
                    .messages
                    .push(arrival.held.clone());
            }
            let window = NonZeroUsize::new(step.window).expect("a window above zero");
            let pulled = pull(&mut server, &step.ask.ask(), cursor.as_deref(), window)
                .unwrap_or_else(|refused| panic!("{shown}: {refused}"));
            let taken: Vec<String> = (pulled.messages.iter())
                .map(|m| format!("{} {}", m.leaf, server.locate(&m.leaf, &m.raw)))
                .collect();
            assert_eq!(taken, step.takes, "{shown}: what it took");
            assert_eq!(pulled.searched, step.searched, "{shown}: what it said");
            let returned = Cursor::parse(&pulled.cursor).expect("a cursor");
            assert_eq!(returned, step.cursor, "{shown}: its cursor");
            cursor = Some(pulled.cursor);
        }
        replayed += 1;
    }
    assert!(replayed > 0, "the bundle has no tape");
}
