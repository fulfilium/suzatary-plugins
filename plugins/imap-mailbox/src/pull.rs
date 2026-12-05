//! One pull, as a function: the folders the server holds, what each was asked and where the
//! cursor stood, to the messages taken and the cursor after them.
//!
//! The pull goes folder by folder. In each folder it searches for what the ask matches, keeps the
//! UIDs the cursor has not passed, takes the first `window` of them and fetches those. The
//! folder's frontier then moves to the highest UID the server returned, never to the end of the
//! window, so the cursor never passes a UID this plugin did not return. A pull that finds more
//! than a window says so in `searched`, and the next pull continues from the frontier.

use std::collections::{BTreeMap, BTreeSet};
use std::num::NonZeroUsize;
use std::ops::Bound::{Excluded, Unbounded};

use crate::cursor::{Cursor, Frontier, Uid, Validity};

/// How many UIDs a pull takes from a folder: at 50 messages of the usual size, a window stays
/// well under the host's 8 MiB cap on what one call answers.
pub const WINDOW: NonZeroUsize = NonZeroUsize::new(50).unwrap();

/// One folder as the server listed it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Folder {
    pub name: String,
    pub junk: bool,
}

/// What a call is asked to pull, with `K` the server's search key.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Ask<K> {
    /// Every folder but junk, onward from the cursor; `K` is the day to start from.
    Routine(K),
    /// A search of older mail: the newest matches of every folder but junk.
    Older(Vec<K>),
    /// The newest messages of the junk folder.
    Junk,
}

/// Whether the owner has read it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Seen {
    Unseen,
    Seen,
}

/// One message to land: the folder it came from, and the bytes the server sent.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Message {
    pub leaf: String,
    pub seen: Seen,
    pub raw: Vec<u8>,
}

/// What a pull answers.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Pulled {
    pub messages: Vec<Message>,
    pub cursor: Vec<u8>,
    /// One line for each folder looked at, and one for a cursor that could not be read.
    pub searched: Vec<String>,
}

/// A pull that could not answer at all.
#[derive(Debug, thiserror::Error)]
pub enum Failure {
    #[error("listing the folders: {0}")]
    Listing(String),
    #[error("printing the cursor: {0}")]
    Cursor(#[from] serde_json::Error),
}

/// The read-only session a pull reads through. `Key` is what the server's search takes.
pub trait Server {
    type Key;

    fn folders(&mut self) -> Result<Vec<Folder>, String>;
    fn examine(&mut self, folder: &str) -> Result<Validity, String>;
    /// The UIDs of the examined folder that match, as the server listed them.
    fn search(&mut self, criteria: &[Self::Key]) -> Result<Vec<u32>, String>;
    /// Each of `uids` that the server still holds, with the bytes it sent.
    fn fetch(&mut self, uids: &[Uid]) -> Result<Vec<(u32, Vec<u8>)>, String>;
}

impl<K> Ask<K> {
    /// The folders this ask reads: the junk folder for a junk sweep, the rest for the others.
    fn reads(&self, folder: &Folder) -> bool {
        folder.junk == matches!(self, Ask::Junk)
    }

    fn criteria(&self) -> &[K] {
        match self {
            Ask::Routine(since) => std::slice::from_ref(since),
            Ask::Older(keys) => keys,
            Ask::Junk => &[],
        }
    }

    /// How a message lands: mail the routine pull finds is new, and the rest is history.
    fn seen(&self) -> Seen {
        match self {
            Ask::Routine(_) => Seen::Unseen,
            Ask::Older(_) | Ask::Junk => Seen::Seen,
        }
    }

    /// Whether a window of this ask continues from the cursor, and the cursor moves with it.
    /// A search of older mail and a junk sweep have no later call to continue in.
    fn advances(&self) -> bool {
        matches!(self, Ask::Routine(_))
    }
}

/// What reading one folder took.
struct Visit {
    messages: Vec<Message>,
    frontier: Option<Frontier>,
    line: String,
}

/// Pull `ask` from `cursor`, `window` UIDs at most from each folder.
///
/// A cursor that cannot be read starts every folder again, which the host's hash check makes
/// harmless, and says so in `searched`. A folder that fails is named in `searched` with its
/// cursor as it was, and the other folders go on.
///
/// # Errors
/// The server cannot list its folders, or the cursor cannot be printed.
pub fn pull<S: Server>(
    server: &mut S,
    ask: &Ask<S::Key>,
    cursor: Option<&[u8]>,
    window: NonZeroUsize,
) -> Result<Pulled, Failure> {
    let mut searched = Vec::new();
    let mut held = match cursor.map(Cursor::parse) {
        None => Cursor::default(),
        Some(Ok(held)) => held,
        Some(Err(refused)) => {
            searched.push(format!("{refused}: every folder starts again"));
            Cursor::default()
        }
    };
    let mut messages = Vec::new();
    let folders = server.folders().map_err(Failure::Listing)?;
    for folder in folders.iter().filter(|folder| ask.reads(folder)) {
        match visit(server, &folder.name, ask, &held, window) {
            Ok(visit) => {
                messages.extend(visit.messages);
                if ask.advances() {
                    held.set(&folder.name, visit.frontier);
                }
                searched.push(visit.line);
            }
            Err(why) => searched.push(format!("{}: not read: {why}", folder.name)),
        }
    }
    Ok(Pulled {
        messages,
        cursor: held.to_bytes()?,
        searched,
    })
}

fn visit<S: Server>(
    server: &mut S,
    name: &str,
    ask: &Ask<S::Key>,
    held: &Cursor,
    window: NonZeroUsize,
) -> Result<Visit, String> {
    let validity = server.examine(name)?;
    let before = held.taken(name, &validity).filter(|_| ask.advances());
    let matching = uids(server.search(ask.criteria())?)?;
    let ahead: Vec<Uid> = match before {
        Some(passed) => matching
            .range((Excluded(passed), Unbounded))
            .copied()
            .collect(),
        None => matching.into_iter().collect(),
    };
    let size = window.get().min(ahead.len());
    let next = if ask.advances() {
        &ahead[..size]
    } else {
        &ahead[ahead.len() - size..]
    };
    let fetched = if next.is_empty() {
        Vec::new()
    } else {
        server.fetch(next)?
    };
    // What the server returned that this call did not ask for is not taken, so the frontier can
    // only reach a UID of the window.
    let taken: BTreeMap<Uid, Vec<u8>> = fetched
        .into_iter()
        .filter_map(|(uid, raw)| {
            let uid = Uid::new(uid).filter(|uid| next.binary_search(uid).is_ok())?;
            Some((uid, raw))
        })
        .collect();
    let line = match (taken.keys().next(), taken.keys().next_back()) {
        (Some(first), Some(last)) => format!(
            "{name} (uidvalidity {validity}): {} taken, UIDs {first}-{last}, {} more matching",
            taken.len(),
            ahead.len() - next.len(),
        ),
        _ => format!("{name} (uidvalidity {validity}): nothing"),
    };
    let reached = taken.keys().next_back().copied().or(before);
    let seen = ask.seen();
    Ok(Visit {
        messages: taken
            .into_values()
            .map(|raw| Message {
                leaf: name.to_owned(),
                seen,
                raw,
            })
            .collect(),
        frontier: reached.map(|taken| Frontier { validity, taken }),
        line,
    })
}

/// The UIDs the server listed, as a set, so the order they came in decides nothing. A UID of 0
/// is the server's error.
fn uids(listed: Vec<u32>) -> Result<BTreeSet<Uid>, String> {
    listed
        .into_iter()
        .map(|uid| Uid::new(uid).ok_or_else(|| "the search listed UID 0".to_owned()))
        .collect()
}
