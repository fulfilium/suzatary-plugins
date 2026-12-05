//! The cursor: where the next pull starts in the mailbox's history.
//!
//! A first pull has no history to follow, so it lists the mailbox newest first, a page at a time,
//! and remembers the history id the mailbox had when it began. Once the listing is spent, a pull
//! follows the history from that id.

use std::fmt;

use serde::{Deserialize, Serialize};

/// Gmail's `historyId`: a number that grows with every change to the mailbox, spelt as a string.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(try_from = "String", into = "String")]
pub struct HistoryId(u64);

impl TryFrom<String> for HistoryId {
    type Error = std::num::ParseIntError;

    fn try_from(text: String) -> Result<Self, Self::Error> {
        text.parse().map(Self)
    }
}

impl From<HistoryId> for String {
    fn from(id: HistoryId) -> Self {
        id.0.to_string()
    }
}

impl fmt::Display for HistoryId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// How far the mailbox has been read.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "state", rename_all = "snake_case", deny_unknown_fields)]
pub enum Cursor {
    /// Nothing has been read.
    Fresh,
    /// The listing is partly read: `page` is the next page of it, and `history` is where the
    /// mailbox stood when it began.
    Backfill { history: HistoryId, page: String },
    /// Every change up to `history` has been returned.
    Caught { history: HistoryId },
}

/// Bytes that are not a cursor of this plugin.
#[derive(Debug, thiserror::Error)]
#[error("not this plugin's cursor: {0}")]
pub struct NotACursor(#[from] serde_json::Error);

impl Cursor {
    /// Read the bytes a pull returned.
    ///
    /// # Errors
    /// Bytes this plugin did not write.
    pub fn parse(bytes: &[u8]) -> Result<Self, NotACursor> {
        Ok(serde_json::from_slice(bytes)?)
    }

    /// The bytes [`Cursor::parse`] reads back as this cursor.
    ///
    /// # Errors
    /// Never in practice: a cursor is strings, which JSON prints.
    pub fn to_bytes(&self) -> Result<Vec<u8>, serde_json::Error> {
        serde_json::to_vec(self)
    }
}
