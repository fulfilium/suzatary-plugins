//! The cursor: for each folder, the generation of its UIDs and the highest UID taken in it.
//!
//! A folder's frontier says that every message of that generation with a UID up to `taken` and
//! matching the ask has been returned. A folder that has returned nothing has no frontier, so a
//! frontier always names a UID.

use std::collections::BTreeMap;
use std::fmt;
use std::num::NonZeroU32;

use serde::{Deserialize, Serialize};

/// A message's UID. The server never assigns 0.
pub type Uid = NonZeroU32;

/// The server's UIDVALIDITY for a folder: UIDs mean the same message only while it is the same.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(transparent)]
pub struct Validity(String);

impl Validity {
    #[must_use]
    pub fn new(text: impl Into<String>) -> Self {
        Self(text.into())
    }
}

impl fmt::Display for Validity {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// How far a folder has been read.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Frontier {
    pub validity: Validity,
    /// The highest UID this plugin returned from the folder in that generation.
    pub taken: Uid,
}

/// Every folder's frontier, by the folder's name.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Cursor {
    folders: BTreeMap<String, Frontier>,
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
    /// Never in practice: a cursor is strings and numbers, which JSON prints.
    pub fn to_bytes(&self) -> Result<Vec<u8>, serde_json::Error> {
        serde_json::to_vec(self)
    }

    /// The highest UID taken from `folder` while its generation is `validity`. A folder the
    /// cursor does not hold, or holds from another generation, has none: it starts again.
    #[must_use]
    pub fn taken(&self, folder: &str, validity: &Validity) -> Option<Uid> {
        let held = self.folders.get(folder)?;
        (held.validity == *validity).then_some(held.taken)
    }

    /// Replace `folder`'s frontier, or drop it when the folder has none.
    pub fn set(&mut self, folder: &str, frontier: Option<Frontier>) {
        match frontier {
            Some(frontier) => {
                self.folders.insert(folder.to_owned(), frontier);
            }
            None => {
                self.folders.remove(folder);
            }
        }
    }
}
