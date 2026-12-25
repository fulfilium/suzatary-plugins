//! One pull, as a function: the ask, the cursor and what Gmail answers to each request, to the
//! messages taken and the cursor after them.
//!
//! A pull makes at most one request for the profile, one for a page of ids and one for each
//! message, so `WINDOW` bounds it below the host's cap on requests. The routine ask follows the
//! mailbox's history; a first routine pull lists the mailbox newest first until the listing is
//! spent (see [`crate::cursor`]).

use std::fmt;
use std::num::NonZeroUsize;

use base64::Engine as _;
use base64::engine::{DecodePaddingMode, GeneralPurpose, GeneralPurposeConfig};
use percent_encoding::{NON_ALPHANUMERIC, utf8_percent_encode};
use serde::Deserialize;
use serde::de::DeserializeOwned;

use crate::cursor::{Cursor, HistoryId};

/// How many messages a pull takes: at the usual size, a window stays well under the host's 8 MiB
/// cap on what one call answers, and its requests under the cap on how many it makes.
pub const WINDOW: NonZeroUsize = NonZeroUsize::new(50).unwrap();

/// The origin every request goes to; its paths all start with [`API`].
pub const ORIGIN: &str = "https://gmail.googleapis.com";

const API: &str = "/gmail/v1/users/me";

/// What one request came back as: a status and a body, or the host's refusal.
pub type Fetched = Result<(u16, Vec<u8>), String>;

/// A calendar day, as a search takes it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Day {
    pub year: i32,
    pub month: u32,
    pub day: u32,
}

/// One condition of a search. A text is printable ASCII with no `"` and no `\`, which the host
/// has checked.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Term {
    Since(Day),
    Before(Day),
    Sender(String),
    Recipient(String),
    Subject(String),
    Body(String),
}

impl Term {
    fn text(&self) -> String {
        let day = |Day { year, month, day }: &Day| format!("{year}/{month}/{day}");
        match self {
            Term::Since(at) => format!("after:{}", day(at)),
            Term::Before(at) => format!("before:{}", day(at)),
            Term::Sender(text) => format!("from:\"{text}\""),
            Term::Recipient(text) => format!("to:\"{text}\""),
            Term::Subject(text) => format!("subject:\"{text}\""),
            Term::Body(text) => format!("\"{text}\""),
        }
    }
}

/// What a call is asked to pull.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Ask {
    /// Every message of mail, from this day and onward from the cursor.
    Routine(Day),
    /// The newest messages that match every term.
    Older(Vec<Term>),
    /// The newest messages in spam.
    Junk,
}

/// Whether the owner has read it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Seen {
    Unseen,
    Seen,
}

/// One message to land: the folder it belongs in, and the bytes Gmail sent.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Message {
    pub leaf: &'static str,
    pub seen: Seen,
    pub raw: Vec<u8>,
}

/// What a pull answers.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Pulled {
    pub messages: Vec<Message>,
    pub cursor: Vec<u8>,
    /// One line for each place looked at, and one for a cursor that could not be read.
    pub searched: Vec<String>,
}

/// A pull that could not answer at all.
#[derive(Debug, thiserror::Error)]
pub enum Failure {
    #[error("{what}: {why}")]
    Refused { what: &'static str, why: String },
    #[error("{what}: Google answered {status}{}", reason.as_ref().map_or_else(String::new, |word| format!(" ({word})")))]
    Status {
        what: &'static str,
        status: u16,
        reason: Option<Reason>,
    },
    #[error("{what}: not the answer expected: {source}")]
    Unreadable {
        what: &'static str,
        source: serde_json::Error,
    },
    #[error("message {id}: its bytes are not base64url")]
    Encoding { id: String },
    #[error("printing the cursor: {0}")]
    Cursor(#[from] serde_json::Error),
}

/// The one word of Google's error body that names why it refused: a `reason` such as
/// `userRateLimitExceeded`, or a `status` such as `PERMISSION_DENIED`. Letters, digits and
/// underscores only, so none of the body's message text can reach a failure.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Reason(String);

impl TryFrom<String> for Reason {
    type Error = String;

    fn try_from(text: String) -> Result<Self, Self::Error> {
        let word = |byte: u8| byte.is_ascii_alphanumeric() || byte == b'_';
        if (1..=64).contains(&text.len()) && text.bytes().all(word) {
            Ok(Self(text))
        } else {
            Err(format!("{text:?} is not a reason"))
        }
    }
}

impl fmt::Display for Reason {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Google's error body: `{"error": {"status": .., "errors": [{"reason": ..}]}}`.
#[derive(Deserialize)]
struct Refusal {
    error: Detail,
}

#[derive(Deserialize)]
struct Detail {
    status: Option<String>,
    #[serde(default)]
    errors: Vec<Cause>,
}

#[derive(Deserialize)]
struct Cause {
    reason: Option<String>,
}

impl Reason {
    /// The first `reason` the body gives, else its `status`; none when the body is not Google's
    /// error or holds no word.
    fn of(body: &[u8]) -> Option<Self> {
        let Refusal { error } = serde_json::from_slice(body).ok()?;
        error
            .errors
            .into_iter()
            .find_map(|cause| cause.reason)
            .or(error.status)
            .and_then(|word| Self::try_from(word).ok())
    }
}

/// Why a request ended the pull: Google's refusal of the account, or its rate limit, which ends
/// the pull early when it has read a message and is a failure when it has not.
enum Halt {
    Failed(Failure),
    RateLimited(Limit),
}

/// Google's rate limit, as the [`Failure::Status`] it is when no message was read.
struct Limit {
    what: &'static str,
    status: u16,
    reason: Option<Reason>,
}

impl From<Limit> for Failure {
    fn from(
        Limit {
            what,
            status,
            reason,
        }: Limit,
    ) -> Self {
        Self::Status {
            what,
            status,
            reason,
        }
    }
}

impl From<Failure> for Halt {
    fn from(failure: Failure) -> Self {
        Self::Failed(failure)
    }
}

/// What the pull says when it stops at Google's rate limit.
const LIMITED: &str = "stopped at Google's rate limit";

/// A message's id, which goes into a path: letters and digits only.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(try_from = "String")]
struct MessageId(String);

impl TryFrom<String> for MessageId {
    type Error = String;

    fn try_from(text: String) -> Result<Self, Self::Error> {
        if !text.is_empty() && text.bytes().all(|byte| byte.is_ascii_alphanumeric()) {
            Ok(Self(text))
        } else {
            Err(format!("{text:?} is not a message id"))
        }
    }
}

#[derive(Deserialize)]
struct Profile {
    #[serde(rename = "historyId")]
    history_id: HistoryId,
}

#[derive(Deserialize)]
struct Listed {
    #[serde(default)]
    messages: Vec<Labelled>,
    #[serde(rename = "nextPageToken")]
    next: Option<String>,
}

#[derive(Deserialize)]
struct Changes {
    #[serde(default)]
    history: Vec<Record>,
    #[serde(rename = "nextPageToken")]
    next: Option<String>,
    #[serde(rename = "historyId")]
    history_id: HistoryId,
}

#[derive(Deserialize)]
struct Record {
    id: HistoryId,
    #[serde(rename = "messagesAdded", default)]
    added: Vec<Added>,
}

#[derive(Deserialize)]
struct Added {
    message: Labelled,
}

/// A message as a listing or a history record names it. A listing carries no labels.
#[derive(Deserialize)]
struct Labelled {
    id: MessageId,
    #[serde(rename = "labelIds", default)]
    labels: Vec<String>,
}

#[derive(Deserialize)]
struct Whole {
    id: MessageId,
    #[serde(rename = "labelIds", default)]
    labels: Vec<String>,
    raw: String,
}

/// What the host answers a request whose body passes its cap on an answer.
const LOST: &str = "lost";

/// The largest message, in bytes, whose raw answer fits under the host's 8 MiB cap: base64 makes
/// it a third larger.
const CARRIED: u64 = 6 * 1024 * 1024;

/// A message read with `format=minimal`: its size and nothing else.
#[derive(Deserialize)]
struct Minimal {
    #[serde(rename = "sizeEstimate")]
    size: u64,
}

/// What reading one message came to.
enum Read {
    Whole(Whole),
    Gone,
    Oversized(u64),
}

/// Gmail encodes a message in base64url, and has been seen to pad it and not to.
const BASE64URL: GeneralPurpose = GeneralPurpose::new(
    &base64::alphabet::URL_SAFE,
    GeneralPurposeConfig::new().with_decode_padding_mode(DecodePaddingMode::Indifferent),
);

const SPAM: &str = "SPAM";

/// The labels of what is not pulled as mail. A draft was never posted, and Gmail saves it as a new
/// message each time.
const NOT_MAIL: [&str; 3] = [SPAM, "TRASH", "DRAFT"];

fn has(labels: &[String], label: &str) -> bool {
    labels.iter().any(|held| held == label)
}

/// The query of a search for mail that matches every term. A listing names no labels, so the query
/// itself leaves drafts out; Gmail's search leaves out spam and trash unasked.
fn search(terms: &[Term]) -> String {
    let words: Vec<String> = terms
        .iter()
        .map(Term::text)
        .chain(["-in:drafts".to_owned()])
        .collect();
    format!("q={}", encoded(&words.join(" ")))
}

/// The folder a message with these labels lands in.
fn leaf(labels: &[String]) -> &'static str {
    if has(labels, SPAM) {
        "Junk"
    } else if has(labels, "INBOX") {
        "INBOX"
    } else if has(labels, "SENT") {
        "Sent"
    } else {
        "All Mail"
    }
}

impl Ask {
    /// How a message lands: mail the routine pull finds is as unread as Gmail says, and the rest
    /// is history.
    fn seen(&self, labels: &[String]) -> Seen {
        match self {
            Ask::Routine(_) if has(labels, "UNREAD") => Seen::Unseen,
            Ask::Routine(_) | Ask::Older(_) | Ask::Junk => Seen::Seen,
        }
    }
}

fn answer(
    get: &mut dyn FnMut(&str) -> Fetched,
    what: &'static str,
    path: &str,
) -> Result<(u16, Vec<u8>), Failure> {
    get(path).map_err(|why| Failure::Refused { what, why })
}

/// A 429, or a 403 for a rate limit (Google answers a quota with either), is a
/// [`Halt::RateLimited`].
fn json<T: DeserializeOwned>(
    what: &'static str,
    (status, body): (u16, Vec<u8>),
) -> Result<T, Halt> {
    if status != 200 {
        let reason = Reason::of(&body);
        let quota = matches!(
            reason.as_ref().map(|word| word.0.as_str()),
            Some("rateLimitExceeded" | "userRateLimitExceeded")
        );
        return Err(if status == 429 || (status == 403 && quota) {
            Halt::RateLimited(Limit {
                what,
                status,
                reason,
            })
        } else {
            Halt::Failed(Failure::Status {
                what,
                status,
                reason,
            })
        });
    }
    serde_json::from_slice(&body)
        .map_err(|source| Halt::Failed(Failure::Unreadable { what, source }))
}

fn encoded(text: &str) -> String {
    utf8_percent_encode(text, NON_ALPHANUMERIC).to_string()
}

/// The messages one listing or one page of history names, and where the cursor stands as they
/// are read.
struct Found {
    stubs: Vec<Labelled>,
    /// The cursor once every stub is read.
    after: Cursor,
    /// `(n, cursor)`: once the first `n` stubs are read, the cursor may be `cursor`.
    steps: Vec<(usize, Cursor)>,
}

impl Found {
    /// A page whose cursor moves only when every stub is read.
    fn page(stubs: Vec<Labelled>, after: Cursor) -> Self {
        Self {
            stubs,
            after,
            steps: Vec::new(),
        }
    }

    /// The cursor once the first `read` stubs are read: `after` when that is all of them, else
    /// the last step reached, and else the cursor the pull was given.
    fn cursor_after(self, read: usize, given: Cursor) -> Cursor {
        if read == self.stubs.len() {
            return self.after;
        }
        self.steps
            .into_iter()
            .rev()
            .find_map(|(n, cursor)| (n <= read).then_some(cursor))
            .unwrap_or(given)
    }
}

/// Pull `ask` from `cursor`, `window` messages at most.
///
/// A cursor that cannot be read starts again, which the host's hash check makes harmless, and
/// says so in `searched`. A history id Gmail no longer keeps does the same.
///
/// Google's rate limit after at least one message was read ends the pull with the messages read
/// so far and the cursor from which the next pull takes the rest. Before that it is a failure,
/// so that an empty answer means only that the ask is spent.
///
/// # Errors
/// Gmail or the host refuses a request, including a rate limit before any message was read; an
/// answer is not what the API documents; or the cursor cannot be printed.
pub fn pull(
    get: &mut dyn FnMut(&str) -> Fetched,
    ask: &Ask,
    cursor: Option<&[u8]>,
    window: NonZeroUsize,
) -> Result<Pulled, Failure> {
    let mut searched = Vec::new();
    let held = match cursor.map(Cursor::parse) {
        None => Cursor::Fresh,
        Some(Ok(held)) => held,
        Some(Err(refused)) => {
            searched.push(format!("{refused}: starting again"));
            Cursor::Fresh
        }
    };
    let given = held.clone();
    let found = match locate(get, ask, held, window, &mut searched) {
        Ok(found) => found,
        Err(Halt::Failed(failure)) => return Err(failure),
        Err(Halt::RateLimited(limit)) => return Err(limit.into()),
    };
    let mut messages = Vec::new();
    let mut read = 0;
    for stub in &found.stubs {
        let id = &stub.id;
        let read_one = match get(&format!("{API}/messages/{}?format=raw", id.0)) {
            Ok((404, _)) => Ok(Read::Gone),
            Ok(fetched) => json::<Whole>("reading a message", fetched).map(Read::Whole),
            Err(why) if why == LOST => {
                let fetched = answer(
                    get,
                    "reading a message",
                    &format!("{API}/messages/{}?format=minimal", id.0),
                )?;
                json::<Minimal>("reading a message", fetched).and_then(|minimal| {
                    if minimal.size > CARRIED {
                        Ok(Read::Oversized(minimal.size))
                    } else {
                        Err(Halt::Failed(Failure::Refused {
                            what: "reading a message",
                            why,
                        }))
                    }
                })
            }
            Err(why) => Err(Halt::Failed(Failure::Refused {
                what: "reading a message",
                why,
            })),
        };
        match read_one {
            Ok(Read::Gone) => searched.push(format!("message {}: gone before it was read", id.0)),
            Ok(Read::Oversized(bytes)) => searched.push(format!(
                "message {}: {bytes} bytes, more than one answer carries: skipped",
                id.0
            )),
            Ok(Read::Whole(whole)) => {
                let raw = BASE64URL
                    .decode(&whole.raw)
                    .map_err(|_| Failure::Encoding {
                        id: whole.id.0.clone(),
                    })?;
                messages.push(Message {
                    leaf: leaf(&whole.labels),
                    seen: ask.seen(&whole.labels),
                    raw,
                });
            }
            Err(Halt::Failed(failure)) => return Err(failure),
            Err(Halt::RateLimited(limit)) if messages.is_empty() => {
                return Err(limit.into());
            }
            Err(Halt::RateLimited(_)) => {
                searched.push(LIMITED.to_owned());
                break;
            }
        }
        read += 1;
    }
    searched.push(format!("{} taken", messages.len()));
    Ok(Pulled {
        messages,
        cursor: found.cursor_after(read, given).to_bytes()?,
        searched,
    })
}

/// The requests before the first message: what the ask names, and the cursor after it.
fn locate(
    get: &mut dyn FnMut(&str) -> Fetched,
    ask: &Ask,
    held: Cursor,
    window: NonZeroUsize,
    searched: &mut Vec<String>,
) -> Result<Found, Halt> {
    Ok(match (ask, held) {
        (Ask::Routine(day), Cursor::Fresh) => {
            let history = history_now(get)?;
            backfill(get, *day, history, None, 0, window)?
        }
        (
            Ask::Routine(day),
            Cursor::Backfill {
                history,
                page,
                read,
            },
        ) => backfill(get, *day, history, page.as_deref(), read, window)?,
        (Ask::Routine(_), Cursor::Caught { history }) => follow(get, history, window, searched)?,
        (Ask::Older(terms), held) => {
            let (stubs, _) = list(get, &search(terms), None, window)?;
            Found::page(stubs, held)
        }
        (Ask::Junk, held) => {
            let scope = format!("labelIds={SPAM}&includeSpamTrash=true");
            let (stubs, _) = list(get, &scope, None, window)?;
            Found::page(stubs, held)
        }
    })
}

/// One page of the first listing without its first `read` ids, which an earlier pull read. The
/// cursor stays on this page, after as many ids as are read, until all are; then it is on the next
/// page, or caught up with `history` when none is left.
fn backfill(
    get: &mut dyn FnMut(&str) -> Fetched,
    day: Day,
    history: HistoryId,
    page: Option<&str>,
    read: usize,
    window: NonZeroUsize,
) -> Result<Found, Halt> {
    let (listed, next) = list(get, &search(&[Term::Since(day)]), page, window)?;
    let stubs: Vec<Labelled> = listed.into_iter().skip(read).collect();
    let after = match next {
        Some(next) => Cursor::Backfill {
            history,
            page: Some(next),
            read: 0,
        },
        None => Cursor::Caught { history },
    };
    let steps = (1..stubs.len())
        .map(|n| {
            let cursor = Cursor::Backfill {
                history,
                page: page.map(str::to_owned),
                read: read + n,
            };
            (n, cursor)
        })
        .collect();
    Ok(Found {
        stubs,
        after,
        steps,
    })
}

fn history_now(get: &mut dyn FnMut(&str) -> Fetched) -> Result<HistoryId, Halt> {
    let profile: Profile = json(
        "reading the profile",
        answer(get, "reading the profile", &format!("{API}/profile"))?,
    )?;
    Ok(profile.history_id)
}

/// One page of ids, newest first, and the token of the next page.
fn list(
    get: &mut dyn FnMut(&str) -> Fetched,
    scope: &str,
    page: Option<&str>,
    window: NonZeroUsize,
) -> Result<(Vec<Labelled>, Option<String>), Halt> {
    let page = page.map_or_else(String::new, |token| {
        format!("&pageToken={}", encoded(token))
    });
    let path = format!("{API}/messages?maxResults={window}&{scope}{page}");
    let listed: Listed = json("listing messages", answer(get, "listing messages", &path)?)?;
    Ok((listed.messages, listed.next))
}

/// The mail added since `history`, one page of records. The cursor moves to the last record
/// taken, or to the mailbox's own history id when the page was the last.
fn follow(
    get: &mut dyn FnMut(&str) -> Fetched,
    history: HistoryId,
    window: NonZeroUsize,
    searched: &mut Vec<String>,
) -> Result<Found, Halt> {
    let path = format!(
        "{API}/history?startHistoryId={history}&historyTypes=messageAdded&maxResults={window}"
    );
    let (status, body) = answer(get, "following the history", &path)?;
    if status == 404 {
        searched.push(format!(
            "history {history} is older than Gmail keeps: starting again"
        ));
        return Ok(Found::page(Vec::new(), Cursor::Fresh));
    }
    let changes: Changes = json("following the history", (status, body))?;
    let total = changes.history.len();
    let mut seen = std::collections::BTreeSet::new();
    let mut added = Vec::new();
    let mut last = None;
    let mut steps = Vec::new();
    let mut taken = 0;
    for record in changes.history {
        let new: Vec<Labelled> = record
            .added
            .into_iter()
            .map(|added| added.message)
            .filter(|message| !NOT_MAIL.iter().any(|label| has(&message.labels, label)))
            .filter(|message| !seen.contains(&message.id.0))
            .collect();
        // The first record is always taken, so a pull never stands still on a record that is
        // larger than a window.
        if taken > 0 && added.len() + new.len() > window.get() {
            break;
        }
        seen.extend(new.iter().map(|message| message.id.0.clone()));
        added.extend(new);
        steps.push((added.len(), Cursor::Caught { history: record.id }));
        last = Some(record.id);
        taken += 1;
    }
    let left = total - taken;
    searched.push(if left == 0 {
        format!("history from {history}: {taken} records")
    } else {
        format!("history from {history}: {taken} records, {left} more on the page")
    });
    let reached = match (last, changes.next) {
        (Some(last), Some(_)) => last,
        (Some(last), None) if left > 0 => last,
        (Some(_) | None, _) => changes.history_id,
    };
    Ok(Found {
        stubs: added,
        after: Cursor::Caught { history: reached },
        steps,
    })
}
